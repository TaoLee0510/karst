# Tests of the merged mode of R/kn_rate_pilot_report.R (design/RATE_PILOT_AMENDMENT_2.md): the 42 ABM-alfak lit4 rows come from a second read-only input root.
# Synthetic input only: 848 small populations made from the dry run's result files (results_local/dry_pilot_rate_*), the real 728-row table, no real data, no HPC result.
# The reference is the code before the amendments (log/SL1_backup/R/kn_pilot_lib.R and kn_rate_pilot_report.R) run in a temporary copy of the study.
#   KN_OUT=results_local Rscript design/tables/rate_pilot/test_merged.R      (cwd: the study folder)
Sys.setenv(KN_STUDY = normalizePath("."))
source("R/kn_boot_guard.R"); source("R/kn_tables_lib.R"); source("R/kn_pilot_lib.R")
ok <- function(name, cond) { cat(if (isTRUE(cond)) "PASS " else "FAIL ", name, "\n", sep = ""); if (!isTRUE(cond)) quit(status = 1L) }
`%||%` <- function(a, b) if (is.null(a)) b else a
tdir <- file.path(KN_OUT, "mg_test"); if (dir.exists(tdir)) Sys.chmod(c(tdir, list.dirs(tdir)), "755"); unlink(tdir, recursive = TRUE); dir.create(tdir, recursive = TRUE)
tbl <- utils::read.delim("design/tables/rate_pilot/pilot_rate_lit.tsv", stringsAsFactors = FALSE, colClasses = c(population_id = "character"))
spec <- kt_pilot_spec(); dev_cond <- spec$condition_id[spec$row <= 12]
side_rows <- which(kn_is_side_line(tbl$generator, tbl$rate_id)); ok("the table has 728 rows, 42 of them the side line", nrow(tbl) == 728L && length(side_rows) == 42L)
tk <- readRDS(file.path(KN_OUT, "dry_pilot_rate_r1", "abm_karst", "abm_karst__MG-J4-P2-s__S160501__r1.rds")); tk$landscape <- NULL
ta <- readRDS(file.path(KN_OUT, "dry_pilot_rate_lit", "abm_alfak", "abm_alfak__MG-J4-P2-s__S160501__lit1.rds")); ta$landscape <- NULL
PATCH <- strrep("ab", 32)
mkpop <- function(root, stem, i, mod = identity, record = FALSE, patch = PATCH, subdir = NULL) {
  x <- if (tbl$generator[i] == "abm_karst") tk else ta; x$row <- tbl[i, ]; x <- mod(x)
  f <- file.path(root, stem, subdir %||% tbl$generator[i], paste0(tbl$population_id[i], ".rds")); dir.create(dirname(f), recursive = TRUE, showWarnings = FALSE); saveRDS(x, f)
  if (record) utils::write.table(data.frame(item = c("task_id", "seed", "cmp:row_md5", "patch_sha256", "finished"), value = c(tbl$population_id[i], tbl$pop_seed[i], kn_row_md5(tbl[i, ]), patch, "now")), paste0(f, ".run.tsv"), sep = "\t", quote = FALSE, row.names = FALSE)
  invisible(f)
}
r1_ids <- unique(sub("__lit[0-9]$", "__r1", tbl$population_id[tbl$generator == "abm_karst" & tbl$condition_id %in% dev_cond]))
mkr1 <- function(root) for (id in r1_ids) { x <- tk; x$row$population_id <- id; x$row$rate_id <- "r1"; x$row$condition_id <- sub("^abm_karst__(.*)__S[0-9]+__r1$", "\\1", id); f <- file.path(root, "ref", "abm_karst", paste0(id, ".rds")); dir.create(dirname(f), recursive = TRUE, showWarnings = FALSE); saveRDS(x, f) }
# the complete input as the pre-amendment code wants it: all 728 rows in one results folder, plus the r1 reference
full <- file.path(tdir, "full"); for (i in seq_len(nrow(tbl))) mkpop(full, "lit", i); mkr1(full)
# the two roots of the merged mode: the first holds the 686 main-line rows, and also COPIES of the 42 side-line rows that are not readable (they must be ignored before they are opened)
one <- file.path(tdir, "one"); for (i in setdiff(seq_len(nrow(tbl)), side_rows)) mkpop(one, "lit", i); mkr1(one)
for (i in side_rows) { f <- file.path(one, "lit", "abm_alfak", paste0(tbl$population_id[i], ".rds")); dir.create(dirname(f), recursive = TRUE, showWarnings = FALSE); writeBin(as.raw(sample(0:255, 300, replace = TRUE)), f) }
two <- file.path(tdir, "two"); for (i in side_rows) mkpop(two, "fast", i, record = TRUE)
cat(sprintf("fixtures: %d files in full, %d in one, %d in two\n", length(list.files(full, recursive = TRUE)), length(list.files(one, recursive = TRUE)), length(list.files(two, recursive = TRUE))))
cols <- c("karyotypes_per_cell", "largest_clone_share", "singleton_karyotype_share", "evenness", paste0("step_share_", c(0:4, "ge5")), "ploidy_share_lt1.5", "ploidy_share_1.5to2.5", "ploidy_share_2.5to3.5", "ploidy_share_3.5to4.5", "ploidy_share_ge4.5")
set.seed(7); card <- data.frame(system_type = "PDX", cells_lo = 100, cells_hi = 199, matrix(round(runif(60 * 15), 2), 60, dimnames = list(NULL, cols)), check.names = FALSE)
card_f <- file.path(tdir, "card.tsv"); utils::write.table(card, card_f, sep = "\t", quote = FALSE, row.names = FALSE)
# the reference: a temporary copy of the study whose two files are the pre-amendment ones
ref <- file.path(tdir, "refstudy"); dir.create(file.path(ref, "R"), recursive = TRUE); dir.create(file.path(ref, "cards")); dir.create(file.path(ref, "isolation")); dir.create(file.path(ref, "design"))
invisible(file.copy(list.files("R", pattern = "[.]R$", full.names = TRUE), file.path(ref, "R"))); invisible(file.copy(c("log/SL1_backup/R/kn_pilot_lib.R", "log/SL1_backup/R/kn_rate_pilot_report.R"), file.path(ref, "R"), overwrite = TRUE))
invisible(file.copy("design/tables", file.path(ref, "design"), recursive = TRUE)); unlink(file.path(ref, "design", "tables", "dry"), recursive = TRUE)
invisible(file.copy("isolation/SEALED.tsv", file.path(ref, "isolation"))); invisible(file.copy(list.files("cards", full.names = TRUE), file.path(ref, "cards")))
common <- c("--days", "30", "--min-days", "1", "--intervals", "2,4,6", "--depths", "50,200,500", "--card", card_f)
run <- function(script, args, env = character(0)) {
  r <- suppressWarnings(system2(file.path(R.home("bin"), "Rscript"), c(script, args), stdout = TRUE, stderr = TRUE, env = env))
  list(status = attr(r, "status") %||% 0L, text = paste(r, collapse = "\n")) }
tree_md5 <- function(d) { f <- sort(list.files(d, recursive = TRUE, full.names = TRUE, all.files = TRUE)); stats::setNames(unname(tools::md5sum(f)), sub(paste0("^", d, "/"), "", f)) }
o_ref <- file.path(full, "report_out")   # the guard allows writes only under the study and KN_OUT (= full for the reference)
r_ref <- run(file.path(ref, "R", "kn_rate_pilot_report.R"), c("--lit", "lit", "--r1", "ref", common, "--out", o_ref), env = c(paste0("KN_OUT=", full), paste0("KN_EXTRA_ALLOWED=", card_f), paste0("RVSIM_LIB=", file.path(tdir, "no_library"))))
if (r_ref$status != 0L) cat(r_ref$text, "\n"); ok("reference: the pre-amendment code runs on the complete 728-row input and gives an outcome", r_ref$status == 0L && file.exists(file.path(o_ref, "outcome.txt")))
KO <- file.path(tdir, "KN_OUT"); dir.create(KO)
mrg <- function(extra = character(0), out = NULL, side = two, stem = "fast", inroot = one, patch = PATCH, ...) {
  args <- c("--merged", "--lit", "lit", "--r1", "ref", common, "--in-root", inroot, "--side-root", side, "--side-stem", stem, "--patch-sha256", patch, extra)
  if (!is.null(out)) args <- c(args, "--out", out)
  run("R/kn_rate_pilot_report.R", args, env = c(paste0("KN_OUT=", KO), paste0("KN_EXTRA_ALLOWED=", paste(inroot, file.path(side, stem), card_f, sep = ":")), paste0("RVSIM_LIB=", file.path(tdir, "no_library")))) }
Sys.chmod(c(one, list.dirs(one), two, list.dirs(two)), "555"); before <- c(tree_md5(one), tree_md5(two))
o_m <- file.path(KO, "merged_default_folder_test"); rm_ <- mrg(out = o_m)
if (rm_$status != 0L) cat(rm_$text, "\n"); ok("merged mode on the same populations (the 42 in the second root, unreadable copies in the first): runs to an outcome", rm_$status == 0L && file.exists(file.path(o_m, "outcome.txt")))
fr <- tree_md5(o_ref); fm <- tree_md5(o_m)
ok("same set of files, same outcome as the pre-amendment code", identical(names(fr), names(fm)) && identical(readLines(file.path(o_ref, "outcome.txt")), readLines(file.path(o_m, "outcome.txt"))))
same <- names(fr)[names(fr) != "RATE_PILOT_REPORT.md"]
diffs <- same[fr[same] != fm[same]]
cat("files differing byte for byte (besides the report text):", if (length(diffs)) paste(diffs, collapse = ", ") else "none", "\n")
ok("every file is byte-identical to the pre-amendment code's (besides the report text)", length(diffs) == 0L)
cond_lines <- function(d) grep("^- ", readLines(file.path(d, "RATE_PILOT_REPORT.md")), value = TRUE)
ok("the conditions of 4.4 in the report text are the same lines", identical(cond_lines(o_ref), cond_lines(o_m)) && length(cond_lines(o_m)) >= 4L)
tx <- readLines(file.path(o_m, "RATE_PILOT_REPORT.md"))
ok("the text cites amendment 2 with its SHA-256, the fast simulator with the patch hash and the checks; no sentence of amendment 1",
   any(grepl("RATE_PILOT_AMENDMENT_2.md, SHA-256 c75eb493f25296742aa7167938b880296530a8a68728138fd0e0c461725b9dba", tx, fixed = TRUE)) && any(grepl("fast ABM-alfak simulator", tx, fixed = TRUE)) && any(grepl(PATCH, tx, fixed = TRUE)) &&
     any(grepl("All 42 run records carry that patch hash", tx, fixed = TRUE)) && !any(grepl("lit4 was tested on ABM-Karst only", tx, fixed = TRUE)) && !any(grepl("RATE_PILOT_AMENDMENT_1", tx, fixed = TRUE)) &&
     !any(grepl("side line|can only keep or enlarge|provisional", tx)))
ok("both generators are judged at all four levels (the runaway table has an ABM-alfak lit4 cell)", any(grepl("|abm_alfak|lit4", utils::read.delim(file.path(o_m, "runaway_by_level.tsv"))$cell, fixed = TRUE)))
ok("the two input roots are unchanged by the run (read only)", identical(before, c(tree_md5(one), tree_md5(two))))
# default output folder of the merged mode
rd <- mrg(); ok("the merged mode's own default output folder is pilot_rate_lit_merged", rd$status == 0L && file.exists(file.path(KO, "pilot", "pilot_rate_lit_merged", "outcome.txt")) && !dir.exists(file.path(KO, "pilot", "pilot_rate_lit")))
# a runaway ABM-alfak lit4 cell now enters (and did not under amendment 1)
Sys.chmod(c(two, list.dirs(two)), "755"); bad_cond <- unique(tbl$condition_id[side_rows])[1L]
two_bad <- file.path(tdir, "two_bad"); for (i in side_rows) mkpop(two_bad, "fast", i, record = TRUE, mod = function(x) { if (x$row$condition_id == bad_cond) { x$timeline$speed_ratio <- 5; x$first_invalid_day <- 10 }; x })
Sys.chmod(c(two, list.dirs(two)), "555")
o_b <- file.path(KO, "bad_runaway"); rb <- mrg(out = o_b, side = two_bad); rv <- utils::read.delim(file.path(o_b, "runaway_by_level.tsv"))
ok("a runaway lit4 ABM-alfak cell enters the rule: the cell fails Part 1 and Part 2, A_lit is empty, the outcome is C", rb$status == 0L && any(!rv$pass[grepl("|abm_alfak|lit4", rv$cell, fixed = TRUE)]) && any(grepl("A_lit = \\{\\} \\(0 day", readLines(file.path(o_b, "RATE_PILOT_REPORT.md")))) && identical(readLines(file.path(o_b, "outcome.txt")), "C"))
# the amendment-1 mode on the first root is still what it was: it does not read the second root, and judges ABM-Karst only at lit4
o_a1 <- file.path(KO, "amend1"); ra1 <- run("R/kn_rate_pilot_report.R", c("--lit", "lit", "--r1", "ref", common, "--in-root", one, "--out", o_a1), env = c(paste0("KN_OUT=", KO), paste0("KN_EXTRA_ALLOWED=", one, ":", card_f), paste0("RVSIM_LIB=", file.path(tdir, "no_library"))))
ok("amendment-1 mode unchanged: runs on the first root alone, 'lit4 was tested on ABM-Karst only', no ABM-alfak lit4 cell", ra1$status == 0L && any(grepl("lit4 was tested on ABM-Karst only", readLines(file.path(o_a1, "RATE_PILOT_REPORT.md")), fixed = TRUE)) &&
     !any(grepl("|abm_alfak|lit4", utils::read.delim(file.path(o_a1, "runaway_by_level.tsv"))$cell, fixed = TRUE)))
# every one of these stops the merged report (no outcome, no report file)
stops <- function(name, r, o, pat) ok(name, r$status != 0L && !file.exists(file.path(o, "outcome.txt")) && !file.exists(file.path(o, "RATE_PILOT_REPORT.md")) && grepl(pat, r$text))
o1 <- file.path(KO, "s_patch"); stops("a wrong patch hash stops it", mrg(out = o1, patch = strrep("cd", 32)), o1, "patch hash")
# (copy of the second root with one change each)
mk_variant <- function(name, edit) { d <- file.path(tdir, name); dir.create(d); invisible(file.copy(file.path(two, "fast"), d, recursive = TRUE)); Sys.chmod(c(d, list.dirs(d)), "755"); edit(file.path(d, "fast")); d }
v1 <- mk_variant("v_seed", function(s) { f <- list.files(s, pattern = "[.]run[.]tsv$", recursive = TRUE, full.names = TRUE)[5L]; r <- utils::read.delim(f, stringsAsFactors = FALSE); r$value[r$item == "seed"] <- "12345"; utils::write.table(r, f, sep = "\t", quote = FALSE, row.names = FALSE) })
o2 <- file.path(KO, "s_seed"); stops("a wrong seed in a run record stops it", mrg(out = o2, side = v1), o2, "seed")
v1b <- mk_variant("v_rowseed", function(s) { f <- list.files(s, pattern = "[.]rds$", recursive = TRUE, full.names = TRUE)[7L]; x <- readRDS(f); x$row$pop_seed <- 1L; saveRDS(x, f) })
o2b <- file.path(KO, "s_rowseed"); stops("a stored row with another seed than the table stops it", mrg(out = o2b, side = v1b), o2b, "stored row differs")
v1c <- mk_variant("v_rowmd5", function(s) { f <- list.files(s, pattern = "[.]run[.]tsv$", recursive = TRUE, full.names = TRUE)[9L]; r <- utils::read.delim(f, stringsAsFactors = FALSE); r$value[r$item == "cmp:row_md5"] <- strrep("0", 32); utils::write.table(r, f, sep = "\t", quote = FALSE, row.names = FALSE) })
o2c <- file.path(KO, "s_rowmd5"); stops("a run record whose row hash is not the table row's (other settings) stops it", mrg(out = o2c, side = v1c), o2c, "row hash")
v1d <- mk_variant("v_norec", function(s) { f <- list.files(s, pattern = "[.]run[.]tsv$", recursive = TRUE, full.names = TRUE)[3L]; file.remove(f) })
o2d <- file.path(KO, "s_norec"); stops("a result without its completed run record stops it", mrg(out = o2d, side = v1d), o2d, "no completed run record")
v2 <- mk_variant("v_missing", function(s) { f <- list.files(s, pattern = "[.]rds", recursive = TRUE, full.names = TRUE); file.remove(f[grepl(basename(f[11L]), f, fixed = TRUE)]) })
o3 <- file.path(KO, "s_missing"); stops("a missing side-line row stops it", mrg(out = o3, side = v2), o3, "have no result")
v3 <- mk_variant("v_dup", function(s) { f <- list.files(s, pattern = "[.]rds$", recursive = TRUE, full.names = TRUE)[13L]; dir.create(file.path(s, "again", "abm_alfak"), recursive = TRUE); file.copy(c(f, paste0(f, ".run.tsv")), file.path(s, "again", "abm_alfak")) })
o4 <- file.path(KO, "s_dup"); stops("a duplicate side-line id (the same result in two places) stops it", mrg(out = o4, side = v3), o4, "duplicate")
v4 <- mk_variant("v_extra", function(s) { f <- list.files(s, pattern = "[.]rds$", recursive = TRUE, full.names = TRUE)[1L]; g <- file.path(dirname(f), "abm_alfak__MG-J4-P2-s__S999999__lit4.rds"); file.copy(f, g); file.copy(paste0(f, ".run.tsv"), paste0(g, ".run.tsv")) })
o5 <- file.path(KO, "s_extra"); stops("a side-line result that is not a row of the table stops it", mrg(out = o5, side = v4), o5, "not a row of the table")
# any missing ABM-alfak row of the first root stops too (here a lit2 row)
Sys.chmod(c(one, list.dirs(one)), "755"); gone <- file.path(one, "lit", "abm_alfak", paste0(tbl$population_id[tbl$generator == "abm_alfak" & tbl$rate_id == "lit2"][4L], c(".rds", ".rds.run.tsv"))); keep <- gone[file.exists(gone)]; invisible(file.rename(keep, paste0(keep, ".off")))
Sys.chmod(c(one, list.dirs(one)), "555"); o6 <- file.path(KO, "s_lit2"); stops("any missing ABM-alfak row stops it (a lit2 row of the first root)", mrg(out = o6), o6, "no result")
Sys.chmod(c(one, list.dirs(one)), "755"); invisible(file.rename(paste0(keep, ".off"), keep)); Sys.chmod(c(one, list.dirs(one)), "555")
# options
o7 <- file.path(KO, "s_opt1"); stops("--allow-missing-alfak is refused in the merged mode", mrg(extra = "--allow-missing-alfak", out = o7), o7, "not available in the merged mode")
r8 <- run("R/kn_rate_pilot_report.R", c("--merged", "--lit", "lit", "--r1", "ref", common, "--in-root", one, "--out", file.path(KO, "s_opt2")), env = c(paste0("KN_OUT=", KO), paste0("KN_EXTRA_ALLOWED=", one, ":", card_f)))
ok("the merged mode without --side-root, --side-stem and --patch-sha256 stops", r8$status != 0L && grepl("needs --side-root", r8$text))
rn <- mrg(out = file.path(KO, "s_opt3"), patch = "not-a-hash"); ok("a patch hash that is not 64 hex digits stops", rn$status != 0L)
rf <- mrg(out = o_m); ok("a second run into the same output folder is refused", rf$status != 0L && grepl("not empty", rf$text))
ro <- mrg(out = file.path(two, "oops")); ok("--out under the second root is refused", ro$status != 0L && grepl("under --side-root", ro$text))
ok("the roots are unchanged after all runs", identical(before, c(tree_md5(one), tree_md5(two))))
Sys.chmod(c(tdir, list.dirs(tdir)), "755")
cat("test_merged: all pass\n")
