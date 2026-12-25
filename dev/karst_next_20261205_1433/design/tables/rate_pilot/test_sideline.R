# Tests of the main line's rate-pilot report after design/RATE_PILOT_AMENDMENT_1.md and of the side-line report (package SL1). Synthetic inputs only:
# small populations made from the dry run's result files (results_local/dry_pilot_rate_*), no real data, no HPC result.
#   KN_OUT=results_local Rscript design/tables/rate_pilot/test_sideline.R      (cwd: the study folder)
Sys.setenv(KN_STUDY = normalizePath("."))
source("R/kn_boot_guard.R"); source("R/kn_tables_lib.R"); source("R/kn_pilot_lib.R")
ok <- function(name, cond) { cat(if (isTRUE(cond)) "PASS " else "FAIL ", name, "\n", sep = ""); if (!isTRUE(cond)) quit(status = 1L) }
tab <- "design/tables"; rp <- file.path(tab, "rate_pilot")
cond <- utils::read.delim(file.path(tab, "conditions.tsv"), stringsAsFactors = FALSE)
spec <- kt_pilot_spec(); I <- c(11, 26, 70); days <- c(30L, 60L, 120L, 240L)
rdp <- utils::read.delim(file.path(rp, "record_days.tsv"), stringsAsFactors = FALSE); rec <- as.numeric(strsplit(rdp$record_days, ";")[[1L]])

# ---- A. the side-line rule as functions ----
lit <- utils::read.delim(file.path(rp, "pilot_rate_lit.tsv"), stringsAsFactors = FALSE)
ok("the rule picks exactly 42 rows of the 728 table: abm_alfak at lit4", sum(kn_is_side_line(lit$generator, lit$rate_id)) == 42L && all(lit$generator[kn_is_side_line(lit$generator, lit$rate_id)] == "abm_alfak") &&
     all(lit$rate_id[kn_is_side_line(lit$generator, lit$rate_id)] == "lit4"))
ok("the file-name rule agrees with the rule on every population id of the table", identical(kn_is_side_file(paste0("/x/abm_alfak/", lit$population_id, ".rds")), kn_is_side_line(lit$generator, lit$rate_id)) &&
     identical(kn_is_side_file(paste0("/x/abm_alfak/", lit$population_id, ".rds.run.tsv.started")), kn_is_side_line(lit$generator, lit$rate_id)))
fake_pop <- function(condition, gen, rate, seed, s = 1, invalid = NA_real_, cells = 1e5) {
  tl <- data.frame(day = rec, cells = cells, speed_ratio = s, phi_1pct = 0.2, stringsAsFactors = FALSE)
  list(row = data.frame(population_id = sprintf("%s__%s__S%d__%s", gen, condition, seed, rate), generator = gen, condition_id = condition, base_seed = seed, rate_id = rate, stringsAsFactors = FALSE),
       timeline = tl, first_invalid_day = invalid, record_days = rec, missing_days = numeric(0))
}
mk_level <- function(rate, alfak_s = 1, alfak_invalid = NA_real_) {
  out <- list()
  for (cnd in spec$condition_id) for (S in 160501:160510) for (g in c("abm_karst", "abm_alfak")) {
    if (g == "abm_alfak" && S > 160503L) next
    out[[length(out) + 1L]] <- fake_pop(cnd, g, rate, S, s = if (g == "abm_alfak" && cnd == "G-w0p8") alfak_s else 1, invalid = if (g == "abm_alfak") alfak_invalid else NA_real_) }
  out
}
mk_levels <- function(lit4_alfak_bad = FALSE, lit3_alfak_bad = FALSE) {
  lv <- stats::setNames(lapply(names(KT$rates_lit), mk_level), names(KT$rates_lit))
  if (lit4_alfak_bad) lv$lit4 <- mk_level("lit4", alfak_s = 5, alfak_invalid = 100)
  if (lit3_alfak_bad) lv$lit3 <- mk_level("lit3", alfak_s = 5, alfak_invalid = 100)
  lv
}
v_all <- kn_rate_validity(lapply(mk_levels(lit4_alfak_bad = TRUE), kn_main_line_pops), days, I, cond)
v_unfiltered <- kn_rate_validity(mk_levels(lit4_alfak_bad = TRUE), days, I, cond)
ok("runaway at lit4 in an ABM-alfak cell (3 of 3 truth-invalid, s = 5) does not enter once the side line is left out", v_all$ok && identical(v_all$A_lit, days) && !any(grepl("abm_alfak\\|lit4", v_all$runaway$cell)))
ok("the same data without the rule would fail the validity (so the rule is what makes the difference)", !v_unfiltered$ok)
v3 <- kn_rate_validity(lapply(mk_levels(lit3_alfak_bad = TRUE), kn_main_line_pops), days, I, cond)
ok("runaway at lit3 in an ABM-alfak cell still enters", !v3$ok && length(v3$A_lit) == 0L && any(!v3$runaway$pass[grepl("abm_alfak\\|lit3", v3$runaway$cell)]))
ok("ABM-Karst cells at lit4 are still judged (a truth-invalid ABM-Karst cell at lit4 fails)",
   { lv <- lapply(mk_levels(), kn_main_line_pops); lv$lit4 <- lapply(lv$lit4, function(p) { if (p$row$generator == "abm_karst" && p$row$condition_id == "G-w0p2" && p$row$base_seed <= 160502L) p$first_invalid_day <- 100; p }); !kn_rate_validity(lv, days, I, cond)$ok })

# ---- B. the report scripts on synthetic result folders ----
tdir <- file.path(KN_OUT, "sl1_test"); if (dir.exists(tdir)) Sys.chmod(c(tdir, list.dirs(tdir)), "755"); unlink(tdir, recursive = TRUE); dir.create(tdir, recursive = TRUE)
tk <- readRDS(file.path(KN_OUT, "dry_pilot_rate_r1", "abm_karst", "abm_karst__MG-J4-P2-s__S160501__r1.rds")); tk$landscape <- NULL
ta <- readRDS(file.path(KN_OUT, "dry_pilot_rate_lit", "abm_alfak", "abm_alfak__MG-J4-P2-s__S160501__lit1.rds")); ta$landscape <- NULL
in_dir <- file.path(tdir, "in"); out_root <- file.path(tdir, "KN_OUT")   # the input root is outside the child's KN_OUT, as on the HPC
dir.create(out_root)
cndn <- "MG-J4-P2-s"
write_pop <- function(stem, tpl, gen, rate, seed, mod = identity, finished = TRUE, root = in_dir) {
  x <- tpl; id <- sprintf("%s__%s__S%d__%s", gen, cndn, seed, rate)
  x$row$population_id <- id; x$row$generator <- gen; x$row$rate_id <- rate; x$row$base_seed <- seed; x$row$beta <- if (rate == "r1") 5e-5 else kt_beta(rate)
  x <- mod(x)
  f <- file.path(root, stem, gen, paste0(id, ".rds")); dir.create(dirname(f), recursive = TRUE, showWarnings = FALSE)
  if (finished) { saveRDS(x, f); writeLines(c("item\tvalue", "task_id\tx", "finished\tnow"), paste0(f, ".run.tsv")) }
  else writeLines(c("item\tvalue", "task_id\tx", "started\t2026-12-06T09:00:00+0000", "slurm_job\t4242"), paste0(f, ".run.tsv.started"))
  id
}
S <- 160501L
cols <- c("karyotypes_per_cell", "largest_clone_share", "singleton_karyotype_share", "evenness", paste0("step_share_", c(0:4, "ge5")),
          "ploidy_share_lt1.5", "ploidy_share_1.5to2.5", "ploidy_share_2.5to3.5", "ploidy_share_3.5to4.5", "ploidy_share_ge4.5")
set.seed(7); card <- data.frame(system_type = "PDX", cells_lo = 100, cells_hi = 199, matrix(round(runif(60 * 15), 2), 60, dimnames = list(NULL, cols)), check.names = FALSE)
card_f <- file.path(tdir, "card.tsv"); utils::write.table(card, card_f, sep = "\t", quote = FALSE, row.names = FALSE)
mini_row <- function(task, gen, rate, seed) data.frame(task = task, population_id = sprintf("%s__%s__S%d__%s", gen, cndn, seed, rate), generator = gen, landscape_id = sprintf("%s__S%d", cndn, seed), condition_id = cndn, set = "M-G patchy",
                                                  block_id = "J4P2", slot = NA, replicate = NA, split = "calibration", base_seed = seed, rate_id = rate, beta = kt_beta(rate), pop_seed = 1L, t0 = NA, end_day = 64L, days_id = "dry_rate")
rows <- list(); k <- 0L
for (rate in paste0("lit", 1:4)) for (gen in c("abm_karst", "abm_alfak")) { k <- k + 1L; rows[[k]] <- mini_row(k, gen, rate, S) }
k <- k + 1L; rows[[k]] <- mini_row(k, "abm_alfak", "lit4", S + 1L)   # a second ABM-alfak lit4 row, never finished (side line)
mini <- do.call(rbind, rows); mini_f <- file.path(tdir, "table.tsv"); utils::write.table(mini, mini_f, sep = "\t", quote = FALSE, row.names = FALSE)
r1_tab <- data.frame(population_id = sprintf("abm_karst__%s__S%d__r1", cndn, S)); r1_f <- file.path(tdir, "r1_table.tsv"); utils::write.table(r1_tab, r1_f, sep = "\t", quote = FALSE, row.names = FALSE)
# main-line rows (finished): ABM-Karst at lit1-lit4, ABM-alfak at lit1-lit3, the r1 reference
for (rate in paste0("lit", 1:4)) invisible(write_pop("sl1_lit", tk, "abm_karst", rate, S))
for (rate in paste0("lit", 1:3)) invisible(write_pop("sl1_lit", ta, "abm_alfak", rate, S))
invisible(write_pop("sl1_r1", tk, "abm_karst", "r1", S))
invisible(write_pop("sl1_lit", ta, "abm_alfak", "lit4", S + 1L, finished = FALSE))   # not finished: only an attempt record
common <- c("--lit", "sl1_lit", "--r1", "sl1_r1", "--days", "30", "--min-days", "1", "--intervals", "2,4,6", "--depths", "50,200,500", "--card", card_f,
            "--table", mini_f, "--r1-table", r1_f, "--in-root", in_dir)
run <- function(script, args, out, env = character(0)) {
  r <- suppressWarnings(system2(file.path(R.home("bin"), "Rscript"), c(script, args, "--out", out), stdout = TRUE, stderr = TRUE, env = c(paste0("KN_OUT=", out_root), paste0("KN_EXTRA_ALLOWED=", in_dir), paste0("RVSIM_LIB=", file.path(tdir, "no_library")), env)))   # no library: a report reads result files only
  list(status = attr(r, "status") %||% 0L, text = paste(r, collapse = "\n"))
}
`%||%` <- function(a, b) if (is.null(a)) b else a
tree_md5 <- function(d) { f <- sort(list.files(d, recursive = TRUE, full.names = TRUE, all.files = TRUE)); stats::setNames(unname(tools::md5sum(f)), sub(paste0("^", d, "/"), "", f)) }
Sys.chmod(c(in_dir, list.dirs(in_dir)), "555"); before_in <- tree_md5(in_dir)   # the input root is read only for the child runs

o_a <- file.path(out_root, "main_a"); ra <- run("R/kn_rate_pilot_report.R", common, o_a)
ok("main report, alfak lit4 not finished (one row never finished, one row not in the folder at all): it runs and is not stopped (the side-line rows are not missing)", ra$status == 0L && file.exists(file.path(o_a, "outcome.txt")))
rep_a <- readLines(file.path(o_a, "RATE_PILOT_REPORT.md"))
ok("the report states 'lit4 was tested on ABM-Karst only' and cites the amendment with its SHA-256",
   any(grepl("lit4 was tested on ABM-Karst only.", rep_a, fixed = TRUE)) && any(grepl("RATE_PILOT_AMENDMENT_1.md", rep_a, fixed = TRUE)) && any(grepl("940e1be32041575082745b28592a9d1ada2fecd2337b88d6c11e98cc39fcd1ae", rep_a, fixed = TRUE)))
ok("the side-line rows are not listed as missing; no ABM-alfak lit4 cell in the runaway table", nrow(utils::read.delim(file.path(o_a, "missing_ids.tsv"))) == 0L &&
     !any(grepl("|abm_alfak|lit4", utils::read.delim(file.path(o_a, "runaway_by_level.tsv"))$cell, fixed = TRUE)) && any(grepl("|abm_karst|lit4", utils::read.delim(file.path(o_a, "runaway_by_level.tsv"))$cell, fixed = TRUE)))
# finish the side-line row S with a runaway truth: truth-invalid from day 10, s = 5, and a clone with copy number 11 at day 90 (the side report's numbers are computed below)
lab <- function(cn) paste(cn, collapse = ".")
base_cn <- rep(2L, 22); c9 <- base_cn; c9[3] <- 9L; c11 <- base_cn; c11[5] <- 11L
snap90 <- stats::setNames(c(900, 60, 40), c(lab(base_cn), lab(c9), lab(c11)))
bad_alfak <- function(x) { x$first_invalid_day <- 10; x$timeline$speed_ratio <- 5; x$snapshots[["90"]] <- snap90; x$seconds <- 7200; x$startup_seconds <- 0; x$peak_memory_mb <- 5000; x }
Sys.chmod(c(in_dir, list.dirs(in_dir)), "755")
invisible(write_pop("sl1_lit", ta, "abm_alfak", "lit4", S, mod = bad_alfak))
Sys.chmod(c(in_dir, list.dirs(in_dir)), "555"); before_in <- tree_md5(in_dir)
o_b <- file.path(out_root, "main_b"); rb <- run("R/kn_rate_pilot_report.R", common, o_b)
ok("main report, one alfak lit4 row now finished (runaway, truth-invalid, s = 5): it runs", rb$status == 0L && file.exists(file.path(o_b, "outcome.txt")))
ma <- tree_md5(o_a); mb <- tree_md5(o_b)
ok("the finished lit4 alfak row does not change the main output: every file of the report is byte-identical", identical(names(ma), names(mb)) && identical(unname(ma), unname(mb)) && length(ma) >= 10L)
ok("the outcome is the same with and without the finished side-line row", identical(readLines(file.path(o_a, "outcome.txt")), readLines(file.path(o_b, "outcome.txt"))))
# the side-line file is not even opened: replace the finished lit4 row by bytes that no reader could parse; the main report is unchanged
bad_f <- file.path(in_dir, "sl1_lit", "abm_alfak", sprintf("abm_alfak__%s__S%d__lit4.rds", cndn, S)); Sys.chmod(c(in_dir, list.dirs(in_dir)), "755")
good_bytes <- readBin(bad_f, "raw", file.size(bad_f)); writeBin(as.raw(sample(0:255, 2000, replace = TRUE)), bad_f)
Sys.chmod(c(in_dir, list.dirs(in_dir)), "555"); o_b2 <- file.path(out_root, "main_b2"); rb2 <- run("R/kn_rate_pilot_report.R", common, o_b2)
ok("the finished side-line file is never read: with unreadable bytes in its place the main report still runs and is byte-identical", rb2$status == 0L && identical(unname(tree_md5(o_a)), unname(tree_md5(o_b2))))
Sys.chmod(c(in_dir, list.dirs(in_dir)), "755"); writeBin(good_bytes, bad_f); Sys.chmod(c(in_dir, list.dirs(in_dir)), "555"); before_in <- tree_md5(in_dir)
# lit3 alfak runaway enters
Sys.chmod(c(in_dir, list.dirs(in_dir)), "755")
invisible(write_pop("sl1_lit", ta, "abm_alfak", "lit3", S, mod = bad_alfak))
Sys.chmod(c(in_dir, list.dirs(in_dir)), "555"); before_in <- tree_md5(in_dir)
o_c <- file.path(out_root, "main_c"); rc <- run("R/kn_rate_pilot_report.R", common, o_c)
ra_c <- utils::read.delim(file.path(o_c, "runaway_by_level.tsv"))
ok("the same runaway truth at lit3 in the ABM-alfak cell enters: the cell fails Part 1 and Part 2 and A_lit is empty",
   rc$status == 0L && any(!ra_c$pass[grepl("|abm_alfak|lit3", ra_c$cell, fixed = TRUE)]) && any(grepl("A_lit = \\{\\} \\(0 day", readLines(file.path(o_c, "RATE_PILOT_REPORT.md")))) && identical(readLines(file.path(o_c, "outcome.txt")), "C"))
# a missing lit3 alfak row stops the report (default), with the option it is listed
Sys.chmod(c(in_dir, list.dirs(in_dir)), "755"); unlink(file.path(in_dir, "sl1_lit", "abm_alfak", paste0("abm_alfak__", cndn, "__S", S, "__lit3.rds*")))
Sys.chmod(c(in_dir, list.dirs(in_dir)), "555"); before_in <- tree_md5(in_dir)
o_d <- file.path(out_root, "main_d"); rd <- run("R/kn_rate_pilot_report.R", common, o_d)
ok("a missing ABM-alfak lit3 row stops the main report: non-zero exit status, no outcome, no report file, the row listed in STOPPED_missing_alfak.tsv",
   rd$status != 0L && !file.exists(file.path(o_d, "outcome.txt")) && !file.exists(file.path(o_d, "RATE_PILOT_REPORT.md")) && grepl("lit3", paste(readLines(file.path(o_d, "STOPPED_missing_alfak.tsv")), collapse = " ")) && grepl("Tao decides", rd$text))
o_e <- file.path(out_root, "main_e"); re <- run("R/kn_rate_pilot_report.R", c(common, "--allow-missing-alfak"), o_e)
ok("with --allow-missing-alfak the row is listed only and the report states the option", re$status == 0L && file.exists(file.path(o_e, "outcome.txt")) &&
     any(grepl("--allow-missing-alfak", readLines(file.path(o_e, "RATE_PILOT_REPORT.md")), fixed = TRUE)) && nrow(utils::read.delim(file.path(o_e, "missing_ids.tsv"))) == 1L)
# a missing deciding row still gives C
Sys.chmod(c(in_dir, list.dirs(in_dir)), "755")
invisible(write_pop("sl1_lit", ta, "abm_alfak", "lit3", S))   # the alfak row is back (clean)
unlink(file.path(in_dir, "sl1_lit", "abm_karst", paste0("abm_karst__", cndn, "__S", S, "__lit2.rds*")))
Sys.chmod(c(in_dir, list.dirs(in_dir)), "555"); before_in <- tree_md5(in_dir)
o_f <- file.path(out_root, "main_f"); rf <- run("R/kn_rate_pilot_report.R", common, o_f)
ok("a missing deciding ABM-Karst row still gives outcome C (not evaluable), listed in missing_ids.tsv, no bag judged",
   rf$status == 0L && identical(readLines(file.path(o_f, "outcome.txt")), "C") && grepl("lit2", paste(readLines(file.path(o_f, "missing_ids.tsv")), collapse = " ")) && !file.exists(file.path(o_f, "span_pooled.tsv")))
Sys.chmod(c(in_dir, list.dirs(in_dir)), "755")
invisible(write_pop("sl1_lit", tk, "abm_karst", "lit2", S))
Sys.chmod(c(in_dir, list.dirs(in_dir)), "555"); before_in <- tree_md5(in_dir)
# --out under the input root is refused; the input root is unchanged by all runs so far (it was read only: mode 555)
rg <- run("R/kn_rate_pilot_report.R", common, file.path(in_dir, "oops"))
ok("--out under --in-root is refused (the input root is read only)", rg$status != 0L && grepl("under --in-root", rg$text) && !dir.exists(file.path(in_dir, "oops")))
ok("the main report wrote nothing under the input root: the tree (files, hashes) is unchanged by every run above", identical(before_in, tree_md5(in_dir)))

# ---- C. the side-line report ----
o_s <- file.path(out_root, "side"); main_before <- tree_md5(o_a)
rs <- run("R/kn_sideline_lit4_report.R", c("--lit", "sl1_lit", "--days", "30,60", "--intervals", "2,4,6", "--table", mini_f, "--in-root", in_dir), o_s)
ok("side report runs on the same folder", rs$status == 0L && file.exists(file.path(o_s, "SIDELINE_REPORT.md")))
ss <- utils::read.delim(file.path(o_s, "sideline_status.tsv"))
ok("status: 2 rows of the side line, 1 finished, 1 not finished (its attempt started time and job shown); the main-line rows are not in it",
   nrow(ss) == 2L && sum(ss$finished) == 1L && all(grepl("lit4", ss$population_id)) && any(ss$attempt_slurm_job == 4242, na.rm = TRUE) && any(grepl("2026-12-06T09:00:00", ss$attempt_started)))
sp <- utils::read.delim(file.path(o_s, "sideline_populations.tsv")); sd <- utils::read.delim(file.path(o_s, "sideline_by_day.tsv"), check.names = FALSE)
ok("run time (2 h) and memory of the finished row", nrow(sp) == 1L && abs(sp$hours - 2) < 1e-9 && sp$peak_memory_mb == 5000)
ok("runaway flags: truth-invalid by END(30) and END(60); s = 5 at T and T + I_2", sp$invalid_by_END_30 && sp$invalid_by_END_60 && sp$s_at_30 == 5 && sp$s_at_30_plus_I2 == 5)
d90 <- sd[sd$day == 90, ]
ok("copy numbers above 8 at day 90: clone share 2/3, cell share 0.1, highest copy number 11 (computed by hand from the planted snapshot)",
   abs(d90$clone_share_above_limit - 2 / 3) < 1e-9 && abs(d90$cell_share_above_limit - 0.1) < 1e-9 && d90$highest_copy_number == 11L && sp$highest_copy_number == 11L)
ok("diversity statistics per record day are present (clones, karyotypes per cell, evenness, largest clone share)", all(c("clones", "karyotypes_per_cell", "evenness", "largest_clone_share") %in% names(sd)) && nrow(sd) == 9L &&
     abs(d90$largest_clone_share - 0.9) < 0.01)
ok("the side report computes no outcome and no span; its folder has no outcome file", !file.exists(file.path(o_s, "outcome.txt")) && !any(grepl("^span_|RATE_PILOT_REPORT", list.files(o_s))) && !any(grepl("^[*]*Outcome", readLines(file.path(o_s, "SIDELINE_REPORT.md")))))
ok("the side report never wrote or read the main report's folder: main_a is unchanged, and the side line's own folder is the only new one", identical(main_before, tree_md5(o_a)))
rs2 <- run("R/kn_sideline_lit4_report.R", c("--lit", "sl1_lit", "--table", mini_f, "--in-root", in_dir), file.path(out_root, "pilot_rate_lit"))
ok("the side report refuses the main report's folder name as --out", rs2$status != 0L && grepl("own folder", rs2$text))
rs3 <- run("R/kn_sideline_lit4_report.R", c("--lit", "sl1_lit", "--table", mini_f, "--in-root", in_dir), file.path(in_dir, "oops2"))
ok("the side report refuses --out under the input root", rs3$status != 0L && !dir.exists(file.path(in_dir, "oops2")))
ok("the side report wrote nothing under the input root either", identical(before_in, tree_md5(in_dir)))
Sys.chmod(c(in_dir, list.dirs(in_dir)), "755")

# ---- D. after SL3: parallel reading, provisional outcome, notes, fresh output folders, side report with no finished row ----
lit_dir <- file.path(in_dir, "sl1_lit")
fk <- sort(list.files(file.path(lit_dir, "abm_karst"), pattern = "[.]rds$", full.names = TRUE)); fk <- c(fk, list.files(file.path(in_dir, "sl1_r1", "abm_karst"), pattern = "[.]rds$", full.names = TRUE))
ok("B1: reading one file per forked process gives the serial result: kn_load_pops with 1 and with 2 workers equals the serial reading", {
  ser <- kn_load_pops_serial(lit_dir); options(kn.report.cores = 1L); a1 <- kn_load_pops(lit_dir); options(kn.report.cores = 2L); a2 <- kn_load_pops(lit_dir); options(kn.report.cores = NULL)
  identical(ser, a1) && identical(ser, a2) && length(ser) >= 7L })
ok("B1: kn_sim_timepoints with 1 and with 2 workers equals the serial loop (bag, n_missing_timepoints and left_out attributes, excluded population too)", {
  I2 <- c(2, 4, 6); D2 <- c(50, 200, 500); fk2 <- fk; res <- list()
  for (ex in c(FALSE, TRUE)) { ser <- kn_sim_timepoints_serial(fk2, 30L, I2, D2, exclude_invalid = ex); options(kn.report.cores = 1L); a1 <- kn_sim_timepoints(fk2, 30L, I2, D2, exclude_invalid = ex); options(kn.report.cores = 2L); a2 <- kn_sim_timepoints(fk2, 30L, I2, D2, exclude_invalid = ex); options(kn.report.cores = NULL); res[[length(res) + 1L]] <- identical(ser, a1) && identical(ser, a2) }
  all(unlist(res)) })
ok("B1: the number of workers comes from the option, KN_REPORT_CORES or SLURM_CPUS_PER_TASK, default 1; nonsense stops", {
  options(kn.report.cores = NULL); on <- Sys.getenv(c("KN_REPORT_CORES", "SLURM_CPUS_PER_TASK"), NA); Sys.unsetenv(c("KN_REPORT_CORES", "SLURM_CPUS_PER_TASK")); d0 <- kn_report_cores()
  Sys.setenv(SLURM_CPUS_PER_TASK = "6"); d1 <- kn_report_cores(); Sys.setenv(KN_REPORT_CORES = "3"); d2 <- kn_report_cores(); options(kn.report.cores = 5L); d3 <- kn_report_cores(); options(kn.report.cores = 0L); d4 <- inherits(try(kn_report_cores(), silent = TRUE), "try-error"); options(kn.report.cores = NULL)
  Sys.unsetenv(c("KN_REPORT_CORES", "SLURM_CPUS_PER_TASK")); identical(c(d0, d1, d2, d3), c(1L, 6L, 3L, 5L)) && d4 })
for (nc in c(1L, 2L)) {
  r1 <- try(kn_by_file(c("a", "b", "c"), function(f) if (f == "b") stop("boom") else 1, cores = nc), silent = TRUE)
  r2 <- try(kn_by_file(c("a", "b", "c"), function(f) if (f == "b") tools::pskill(Sys.getpid(), 9) else 1, cores = nc), silent = TRUE)
  ok(sprintf("B1: a failed worker and a killed worker stop the read and name the file (%d worker(s)); never a missing population", nc),
     inherits(r1, "try-error") && grepl("could not be read", r1) && grepl("b \\[", r1) && inherits(r2, "try-error") && grepl("killed or failed", r2) && grepl("b \\[", r2))
}
# at report level: one unreadable result file stops the main report; it is not reported as a missing population
in2 <- file.path(tdir, "in2"); dir.create(in2); invisible(file.copy(list.files(in_dir, full.names = TRUE), in2, recursive = TRUE))
bytes <- file.path(in2, "sl1_lit", "abm_karst", sprintf("abm_karst__%s__S%d__lit1.rds", cndn, S)); writeBin(as.raw(sample(0:255, 500, replace = TRUE)), bytes)
args2 <- common; args2[match("--in-root", args2) + 1L] <- in2
o_x <- file.path(out_root, "main_x"); rx <- run("R/kn_rate_pilot_report.R", args2, o_x, env = paste0("KN_EXTRA_ALLOWED=", in2))
ok("B1: an unreadable result file stops the main report (non-zero exit, no outcome, not listed as missing)", rx$status != 0L && !file.exists(file.path(o_x, "outcome.txt")) && !file.exists(file.path(o_x, "missing_ids.tsv")) && grepl("could not be read", rx$text))
unlink(in2, recursive = TRUE)
# the report's output does not depend on the number of workers
o_c2 <- file.path(out_root, "main_c2"); rc2 <- run("R/kn_rate_pilot_report.R", c(common, "--cores", "2"), o_c2)
o_c3 <- file.path(out_root, "main_c3"); rc3 <- run("R/kn_rate_pilot_report.R", common, o_c3, env = "SLURM_CPUS_PER_TASK=2")
ok("B1: the main report with --cores 2 and with SLURM_CPUS_PER_TASK=2 is byte-identical to the report with one worker", rc2$status == 0L && rc3$status == 0L && identical(tree_md5(o_a), tree_md5(o_c2)) && identical(tree_md5(o_a), tree_md5(o_c3)))
# M3 and the citation of log/MAIN.md in the report text
ok("M3: the report says that leaving out the lit4 ABM-alfak cells can only keep or enlarge the set of admissible days; and cites log/MAIN.md for what had been seen",
   any(grepl("Leaving out the lit4 ABM-alfak cells can only keep or enlarge the set of admissible days; it makes the runaway check easier, not harder.", rep_a, fixed = TRUE)) && any(grepl("log/MAIN.md", rep_a, fixed = TRUE)) && any(grepl("answering SL3 m1", rep_a, fixed = TRUE)))
# M2: provisional outcome with --allow-missing-alfak (the lit3 alfak row is missing in this run)
Sys.chmod(c(in_dir, list.dirs(in_dir)), "755"); unlink(file.path(in_dir, "sl1_lit", "abm_alfak", paste0("abm_alfak__", cndn, "__S", S, "__lit3.rds*")))
o_p <- file.path(out_root, "main_p"); rp2 <- run("R/kn_rate_pilot_report.R", c(common, "--allow-missing-alfak"), o_p)
txt <- readLines(file.path(o_p, "RATE_PILOT_REPORT.md")); oc <- readLines(file.path(o_p, "outcome.txt"))
ok("M2: with --allow-missing-alfak the outcome is marked provisional (report and outcome.txt, the letter first) and the incomplete cell is listed beside it",
   rp2$status == 0L && grepl("^[ABC] \\(provisional: 1 ABM-alfak cells not fully judged\\)$", oc) && any(grepl("^[*][*]Outcome: [ABC] \\(provisional: 1 ABM-alfak cells not fully judged\\)", txt)) &&
     any(grepl("lit3 MG-J4-P2-s: 0 of 1 rows present (NOT judged: no row)", txt, fixed = TRUE)) && which(grepl("lit3 MG-J4-P2-s: 0 of 1", txt, fixed = TRUE)) < which(grepl("^Days ", txt)) &&
     !any(grepl("At lit1-lit3 both generators are judged as before.", txt, fixed = TRUE)) && file.exists(file.path(o_p, "alfak_cells_not_fully_judged.tsv")))
ok("M2: without the option (all rows present) the report is not marked provisional", !any(grepl("provisional", rep_a)) && !grepl("provisional", readLines(file.path(o_a, "outcome.txt"))))
invisible(write_pop("sl1_lit", ta, "abm_alfak", "lit3", S))
# m6: a non-empty output folder is refused; the folder of a stopped run (only STOPPED_missing_alfak.tsv) may be used again
rr <- run("R/kn_rate_pilot_report.R", common, o_a); ok("m6: the main report refuses an output folder that already holds a report, and leaves it as it was", rr$status != 0L && grepl("not empty", rr$text) && identical(ma, tree_md5(o_a)))
Sys.chmod(c(in_dir, list.dirs(in_dir)), "755"); unlink(file.path(in_dir, "sl1_lit", "abm_alfak", paste0("abm_alfak__", cndn, "__S", S, "__lit3.rds*")))
o_st <- file.path(out_root, "main_st"); rs1 <- run("R/kn_rate_pilot_report.R", common, o_st)
invisible(write_pop("sl1_lit", ta, "abm_alfak", "lit3", S)); rs2b <- run("R/kn_rate_pilot_report.R", common, o_st)
ok("m6: after a stop the same folder can be used again once the row exists (only the STOPPED file was in it, and it is removed)", rs1$status != 0L && rs2b$status == 0L && !file.exists(file.path(o_st, "STOPPED_missing_alfak.tsv")) && identical(ma, tree_md5(o_st)))
rs_again <- run("R/kn_sideline_lit4_report.R", c("--lit", "sl1_lit", "--days", "30,60", "--intervals", "2,4,6", "--table", mini_f, "--in-root", in_dir), o_s)
ok("m6: the side report refuses a non-empty output folder", rs_again$status != 0L && grepl("not empty", rs_again$text))
# M1: the side report with no finished row (and a side report with 2 workers equals the one with 1)
in0 <- file.path(tdir, "in0"); dir.create(in0)
for (sd in c(S, S + 1L)) invisible(write_pop("sl1_lit", ta, "abm_alfak", "lit4", sd, finished = FALSE, root = in0))
o_0 <- file.path(out_root, "side0"); r0 <- run("R/kn_sideline_lit4_report.R", c("--lit", "sl1_lit", "--days", "30,60", "--intervals", "2,4,6", "--table", mini_f, "--in-root", in0), o_0, env = paste0("KN_EXTRA_ALLOWED=", in0))
s0 <- utils::read.delim(file.path(o_0, "sideline_status.tsv"))
ok("M1: the side report works with 0 finished rows: status of every row (none finished, attempt shown), the report text, no population table", r0$status == 0L && nrow(s0) == 2L && !any(s0$finished) && file.exists(file.path(o_0, "SIDELINE_REPORT.md")) &&
     any(grepl("Finished: 0.", readLines(file.path(o_0, "SIDELINE_REPORT.md")), fixed = TRUE)) && !file.exists(file.path(o_0, "sideline_populations.tsv")))
o_n <- file.path(out_root, "side_nofolder"); rn <- run("R/kn_sideline_lit4_report.R", c("--lit", "sl1_lit", "--days", "30,60", "--intervals", "2,4,6", "--table", mini_f, "--in-root", file.path(tdir, "no_such_root")), o_n, env = paste0("KN_EXTRA_ALLOWED=", file.path(tdir, "no_such_root")))
ok("M1: the side report works when the results folder holds nothing of the side line at all", rn$status == 0L && !any(utils::read.delim(file.path(o_n, "sideline_status.tsv"))$finished))
o_s2 <- file.path(out_root, "side_c2"); rs_c2 <- run("R/kn_sideline_lit4_report.R", c("--lit", "sl1_lit", "--days", "30,60", "--intervals", "2,4,6", "--table", mini_f, "--in-root", in_dir, "--cores", "2"), o_s2)
ok("B1: the side report reads its files with the same per-file reading; 2 workers give the same files as the first side report (1 worker, 1 finished row)", rs_c2$status == 0L && identical(tree_md5(o_s), tree_md5(o_s2)))
ok("m9: the side report notes that medians over finished rows favour fast populations and that full-snapshot statistics are not comparable with the 65-640-cell time points",
   { tt <- paste(readLines(file.path(o_s, "SIDELINE_REPORT.md")), collapse = " "); grepl("favour fast populations", tt) && grepl("cannot be compared with the 65-640-cell time points", tt) && grepl("died_out_bag", tt) })
Sys.chmod(c(in_dir, list.dirs(in_dir)), "755")
cat("test_sideline: all pass\n")
