# test_kn_l2d_cpl_fc_fix_Ver3.R -- the findings of the audit log/L2D_C.F4.md that a function can show, each run against the FIRST version (it must fail there) and against the Ver2 file (it must pass); step L2D_C.F4_fix.
#   Rscript R/tests/test_kn_l2d_cpl_fc_fix_Ver3.R       (optional: KN_L2D_CPLFC_SCRATCH = the scratch folder of the chain run, for the findings that need a record of the chain: 2)
# The first versions are loaded into an environment of their own (their functions find their own KL2F there); the Ver2 files are sourced normally. The findings that the shell flow or the whole chain show are in
# R/tests/test_kn_l2d_cpl_fc_shell_Ver3.sh (3, 4, 5b, 7c, 19, 24) and R/tests/test_kn_l2d_cpl_fc_chain_Ver3.R (1, 5, 6, 7, 11, 12, 14, 16, 17, 20, 23). SYNTHETIC inputs only.
args_ <- commandArgs(trailingOnly = FALSE)
here <- dirname(normalizePath(sub("^--file=", "", args_[grep("^--file=", args_)])))
study <- normalizePath(file.path(here, "..", ".."))
Sys.setenv(KN_STUDY = study)
n_ok <- 0L; fails <- 0L
ok <- function(cond, msg) { p <- isTRUE(cond); cat(if (p) "PASS " else "FAIL ", msg, "\n", sep = ""); if (p) n_ok <<- n_ok + 1L else fails <<- fails + 1L; invisible(p) }
`%||%` <- function(a, b) if (is.null(a)) b else a
suppressPackageStartupMessages(library(digest))
for (f in c("kn_split_guard.R", "kn_run2_lib.R", "kn_measures.R", "kn_forecast_measures.R", "kn_e4_lib.R", "kn_e2_lib.R", "kn_run2_truth_lib.R", "kn_l2d_cpl_prefit_Ver2.R", "kn_l2d_cpl_fc_lib_Ver3.R", "kn_l2d_cpl_fc_units_Ver3.R", "kn_l2d_cpl_fc_make_tasks_Ver3.R", "kn_l2d_cpl_fc_score_Ver3.R"))
  source(file.path(study, "R", f))
kn_run2_assert_guard <- function() invisible(TRUE)
e1 <- new.env(parent = globalenv())
for (f in c("kn_l2d_cpl_fc_lib.R", "kn_l2d_cpl_fc_units.R", "kn_l2d_cpl_fc_make_tasks.R", "kn_l2d_cpl_fc_score.R")) sys.source(file.path(study, "R", f), envir = e1)
v1 <- function(n) get(n, envir = e1)
rl <- function(f) readLines(file.path(study, f), warn = FALSE)
cat("== the first versions are loaded in their own environment; the Ver2 files are the global ones ==\n")
# ---- 8: the triggers take the share of ONE member
mk_rows <- function(n_each) data.frame(variant = rep(c("F-L2d-U0", "F-L2d-U2", "F-L2d-U3"), each = n_each), stringsAsFactors = FALSE)
rows <- mk_rows(20L); cls <- data.frame(class = rep("ok", 60L), final = FALSE, last_exit_code = NA_integer_, stringsAsFactors = FALSE)
cls$class[41:42] <- "failed_crash"; cls$final[41:42] <- TRUE; cls$last_exit_code[41:42] <- 7L        # 2 of the 20 U3 rows (10%) are final failures
t1 <- v1("kl2f_s4d_triggers")("fc_first", rows, cls); t2 <- kl2f_s4d_triggers("fc_first", rows, cls)
ok(isFALSE(t1$holds[t1$trigger == 3L]) && abs(t1$value[t1$trigger == 3L] - 2 / 60) < 1e-12, "audit 8, the first version pools the share over the forms of a table: U3 alone with 10% gives 3.3% and trigger 3 does not hold (the defect)")
ok(isTRUE(t2$holds[t2$trigger == 3L]) && abs(t2$value[t2$trigger == 3L] - 0.1) < 1e-12 && identical(t2$member[t2$trigger == 3L], "F-L2d-U3") && is.na(t2$member[t2$trigger == 1L]), "audit 8, Ver2: the share of ONE member decides (10% of U3), the row names the member, trigger 1 names none")
um <- c(rep(NA, 20), rep(NA, 20), c(rep("engine error caught and recorded: x", 4L), rep(NA, 16))); dm <- rep(NA_character_, 60L); dm[1:60] <- NA
tt <- kl2f_trigger4_by_member(ifelse(is.na(um), "", um), ifelse(is.na(dm), "", dm), rows$variant); t4 <- kl2f_s4d_triggers("fc_first", rows, cls, tt)
ok(isTRUE(t4$holds[t4$trigger == 4L]) && identical(t4$member[t4$trigger == 4L], "F-L2d-U3") && abs(t4$value[t4$trigger == 4L] - 0.2) < 1e-12, "audit 8, Ver2: trigger 4 is the largest share of one form's rows with an engine error where the default has none (U3: 4 of 20), the row names it")
# ---- 13: the kept split has its list
pl <- data.frame(dataset_id = paste0("d", 1:10), set_id = "str", generator = "abm_karst", stringsAsFactors = FALSE)
ok(sum(v1(".kl2f_plan_cell")(pl, "str", "kept", "in")) == 10L && sum(.kl2f_plan_cell(pl, "str", "kept", "in", c("d1", "d2", "d3"))) == 3L && "kept" %in% names(formals(kl2f_rowF)) && !("kept" %in% names(formals(v1("kl2f_rowF")))),
   "audit 13, the first version counts the planned data sets of the kept split as those of the whole set (10) and row F has no list; Ver2 counts the kept ones (3) and passes the list to the row")
# ---- 9 and 15 and 21: the label of the event readings, the sentences of 5.2 and 5.6
t1w <- list(word = "fav", slope = 0.1, low = 0.05, high = 0.2); tpw <- t1w; t2w <- list(word = "fav", slope = 0.1, low = 0.05, high = 0.2)
Dend <- list(first = data.frame(set = "str_chr", axis = -0.593, D_low = 0.01, D_high = 0.03), last = data.frame(set = "p0p25_chr", axis = 0.054, D_low = 0.02, D_high = 0.05))
s1 <- v1("kl2f_trend_sentence")("F-L2d-U3", t1w, tpw, t2w, Dend); s2 <- kl2f_trend_sentence("F-L2d-U3", t1w, tpw, t2w, Dend, "cpl-chr"); s3 <- kl2f_trend_sentence("F-L2d-U3", t1w, tpw, t2w, Dend, "cpl")
ok(!grepl("measured without events", s1$text) && grepl("measured without events", s2$text) && grepl("own medians stand beside", s2$text) && grepl("m0p50 -0.650", s2$text) && !grepl("measured without events", s3$text), "audit 9, the event sentence carries the label `coupling of the level, measured without events` and the event condition's own medians (the first version has neither); the event-free sentence is unchanged")
RF <- data.frame(form = "U3", set = KL2F$levels, axis = unname(KL2F$axis), main = TRUE, word = c("cost", "cost", "none", "help", "help"), row = c("cost", "cost", "none", "help", "help"), stringsAsFactors = FALSE)
cs <- kl2f_curve_sentences(RF); ok(nrow(cs) == 2L && any(grepl("helps in forecasts from level `p0p00` \\(about -0.15\\)", cs$text)) && any(grepl("costs in forecasts up to level `m0p50` \\(about -0.54\\)", cs$text)) && !exists("kl2f_curve_sentences", envir = e1, inherits = FALSE),
   "audit 21, the sentences of 5.2 are made by the code: help at p0p00 and above gives `helps in forecasts from level p0p00 (about -0.15)`, cost at str and m0p50 gives `costs ... up to level m0p50`; the first version makes none")
RF$word <- RF$row <- c("none", "help", "none", "cost", "help"); cs2 <- kl2f_curve_sentences(RF)
ok(nrow(cs2) == 1L && grepl("helps in forecasts from level `p0p25`", cs2$text), "audit 21, a single level in between (help at m0p50, cost at p0p00) gives no sentence; help at the end alone gives `from level p0p25`")
mt <- list(missing = data.frame(set = "m0p25", split_by = "none", at = "all", member = rep(c("truth", "U0", "U3", "T"), c(1, 2, 2, 2)), group = c("good", "good", "all", "good", "all", "good", "all"), quantity = c("p", "little", "much", "little", "much", "little", "much"), median = c(0.2, 0.05, 0.04, 0.03, 0.045, 0.02, 0.01), stringsAsFactors = FALSE),
           pairs = data.frame(set = "m0p25", split_by = "none", at = "all", pair = "U3-U0", group = "all", quantity = "total", sign_word = "lower", stringsAsFactors = FALSE))
ms <- kl2f_miss_sentences(mt, "F-L2d-U3")
ok(nrow(ms) == 1L && grepl("^`U3`: Good karyotypes without data beside a frequent one hold 0.2 of the true population 11, 26 and 70 \\(the horizons pooled\\) days on. On them the default's forecast puts 0.05 too little and the form's 0.03; on all karyotypes of this kind they put 0.04 and 0.045 too much. The forecast from the true landscape itself is off by 0.02 and 0.01. In total the form's error on them is lower.$", ms$text),
   "audit 21, the sentence of 5.6 is made by the code word for word from the note, with the numbers of the tables and the sign word of the total error")
# ---- 11: the axis check exists and is called
ax_cell <- rbind(data.frame(measure = "m3_split", group = "cpl", level_id = KL2F$levels, median = unname(KL2F$axis)), data.frame(measure = "m3_split", group = "cpl-chr", level_id = names(KL2F$axis_event), median = unname(KL2F$axis_event)))
ax_sp <- data.frame(difference = 0.6467, required = 0.7432)
a0 <- kl2f_axis_check_tables(ax_cell, ax_sp); ax_cell$median[1L] <- ax_cell$median[1L] + 0.01; a1 <- kl2f_axis_check_tables(ax_cell, ax_sp); a2 <- kl2f_axis_check_tables(ax_cell[-1L, ], ax_sp)
calls_v1 <- sum(vapply(c("R/kn_l2d_cpl_fc_score.R", "R/kn_l2d_cpl_fc_units.R", "R/kn_l2d_cpl_fc_make_tasks.R", "R/kn_l2d_cpl_fc_refcheck.R", "R/kn_l2d_cpl_fc_task.R"), function(f) sum(grepl("kl2f_check_axis\\(", rl(f))), 0L))
ok(calls_v1 == 0L && !any(a0$beyond_rounding) && sum(a1$beyond_rounding) == 1L && sum(a2$beyond_rounding) == 1L && nrow(a0) == 11L, "audit 11, no script of the first version calls kl2f_check_axis(); Ver2 checks the five values, the four medians with the event and both spans within 0.0005: one value 0.01 off is found, a missing value is found")
# ---- 7: the node bound and the kinds
ok(kl2f_node_bound(198L) == 3L && kl2f_node_bound(1980L) == 39L && kl2f_node_bound(108L) == 2L && kl2f_node_bound(1080L) == 21L && ceiling(0.02 * 195) == 4, "audit 7e, the bound floor(2% of all T): 3 of 198, 39 of 1,980 (B0: 2 and 21), all parts together; the first version's ceiling(2%) of one part of 195 allowed 4")
kk <- data.frame(node = c("a", "b", "c"), kind = c("xeon", "unknown", ""), stringsAsFactors = FALSE)
ok(identical(kl2f_kind_of(kk, "a"), "xeon") && is.na(kl2f_kind_of(kk, "b")) && is.na(kl2f_kind_of(kk, "c")) && is.na(kl2f_kind_of(kk, "z")) && is.na(kl2f_kind_of(NULL, "a")), "audit 7f, a node of kind `unknown` (or no kind) is no kind: the code stops there, as the note says")
# ---- 17: the planned tables and the expected counts
ok(identical(kl2f_planned_tables("B"), c("ref_first", "ref_main", "fc_first", "fc_main", "fc_first_u4", "fc_main_u4")) && identical(kl2f_planned_tables("B0"), c("ref_first", "ref_main", "fc_first", "fc_main")), "audit 17, the classification must name every planned table of the option (B: six, B0: four), not only those that exist")
e <- kl2f_expected_counts("B"); e0 <- kl2f_expected_counts("B0")
ok(e$R1 == 16L && e$R2 == 8L && e$S == 24L && e$C2 == 22L && e$probe == 60L && e$probe_data_sets == 12L && e0$C2 == 12L && e0$probe == 33L && e0$probe_data_sets == 11L, "audit 6 and 16, the counts of note 6 for an option: R1 16, R2 8, S 24, C2 22 (B0: 12), the probe 12 data sets and 60 rows (B0: 11 and 33)")
# ---- the collect step: the bound, a missing part, a short table
cdir <- tempfile("collect"); dir.create(cdir); un <- data.frame(dataset_id = paste0("ds", 1:100), population_id = rep(paste0("p", 1:10), each = 10L), condition_id = "c1", generator = "abm_karst", stage = "timing", stringsAsFactors = FALSE)
mkrows <- function(ids, verdicts = rep("ok", length(ids)), pop = unique(un$population_id), c2 = TRUE) rbind(data.frame(item = "C4", dataset_id = ids, pass = TRUE, verdict = "ok", differ = "", node_new = NA, node_old = NA, kind_new = NA, kind_old = NA, size = NA, usable = TRUE),
  data.frame(item = "C3", dataset_id = ids, pass = TRUE, verdict = "ok", differ = "", node_new = NA, node_old = NA, kind_new = NA, kind_old = NA, size = NA, usable = TRUE), data.frame(item = "C1", dataset_id = ids, pass = TRUE, verdict = verdicts, differ = "", node_new = NA, node_old = NA, kind_new = NA, kind_old = NA, size = NA, usable = TRUE),
  data.frame(item = "C3", dataset_id = paste0("population:", pop), pass = TRUE, verdict = "ok", differ = "", node_new = NA, node_old = NA, kind_new = NA, kind_old = NA, size = NA, usable = TRUE), if (c2) data.frame(item = "C2", dataset_id = "ds1", pass = TRUE, verdict = "ok", differ = "", node_new = NA, node_old = NA, kind_new = NA, kind_old = NA, size = NA, usable = TRUE))
wt <- function(x, f) utils::write.table(x, file.path(cdir, f), sep = "\t", quote = FALSE, row.names = FALSE)
wt(mkrows(un$dataset_id[1:50], pop = paste0("p", 1:5)), "l2d_cpl_fc_refcheck_first_1_of_2.tsv"); r_part <- kl2f_refcheck_collect(cdir, un, "first")
ok(!r_part$ok && any(grepl("not 1 to 2", r_part$lines)), "audit 7 and 17, one part of two is missing: the collect step is not ok and says so")
wt(mkrows(un$dataset_id[51:100], pop = paste0("p", 6:10), c2 = FALSE), "l2d_cpl_fc_refcheck_first_2_of_2.tsv"); r_all <- kl2f_refcheck_collect(cdir, un, "first"); if (!r_all$ok) cat("   collect said:", r_all$lines, "\n"); ok(r_all$ok, "audit 7, both parts, every row passed: the collect step is ok (100 T, bound floor(2%) = 2)")
v3 <- rep("ok", 50L); v3[1:3] <- "ok after the evaluation on a node of the stored side's kind; the size of the first difference: 1e-16"; wt(mkrows(un$dataset_id[51:100], v3, paste0("p", 6:10), c2 = FALSE), "l2d_cpl_fc_refcheck_first_2_of_2.tsv")
r_b <- kl2f_refcheck_collect(cdir, un, "first"); ok(!r_b$ok && any(grepl("above the bound floor\\(2% of all T checked\\) = 2", r_b$lines)), "audit 7e, three of 100 T needed the node rule: above the bound floor(2%) = 2 over ALL parts together: a stop (one part alone would have allowed it)")
# ---- 12: the manifest of stage C's tables
mroot <- tempfile("mroot"); dir.create(file.path(mroot, "tables"), recursive = TRUE)
for (t in c("landscapes", "populations", "datasets")) writeLines(c("a\tb", paste(t, "1", sep = "\t")), file.path(mroot, "tables", sprintf("l2d_cpl_%s.tsv", t)))
shas <- vapply(c("landscapes", "populations", "datasets"), function(t) kn_run2_sha256(file.path(mroot, "tables", sprintf("l2d_cpl_%s.tsv", t))), "")
utils::write.table(data.frame(table = sprintf("l2d_cpl_%s.tsv", names(shas)), rows = 1L, sha256 = unname(shas)), file.path(mroot, "tables", "l2d_cpl_manifest.tsv"), sep = "\t", quote = FALSE, row.names = FALSE)
okm <- kl2f_manifest_check(mroot); writeLines(c("a\tb", "datasets\t2"), file.path(mroot, "tables", "l2d_cpl_datasets.tsv")); em <- tryCatch(kl2f_manifest_check(mroot), error = function(e) conditionMessage(e))
ok(identical(okm, 3L) && grepl("differs from its row in l2d_cpl_manifest.tsv", em) && !exists("kl2f_manifest_check", envir = e1, inherits = FALSE), "audit 12, the data-set, population and landscape tables are compared with their sha256 in l2d_cpl_manifest.tsv: equal passes, a changed table stops (the first version compared nothing)")
# ---- 7: the files a reading of the references' checks leaves for the next commands
rcx <- parse(file.path(study, "R", "kn_l2d_cpl_fc_refcheck_Ver3.R")); for (e in rcx) if (is.call(e) && identical(e[[1L]], as.name("<-")) && is.name(e[[2L]]) && as.character(e[[2L]]) == "kl2f_rc_next_files") eval(e, globalenv())
nd <- tempfile("next"); dir.create(nd)
xx <- data.frame(item = "C1", dataset_id = c("d1", "d2", "d3", "d4"), verdict = c("KINDS: a", "OPEN: b", "OPEN: b", "ok"), node_new = c("n1", "n1", "n2", "n1"), node_old = c("o1", "o2", "o2", "o1"), kind_old = c(NA, "xeon,avx512", "epyc", NA), stringsAsFactors = FALSE)
nx <- kl2f_rc_next_files(xx, nd, "stem", dirname(nd))   # L2D_C.F4_fix2: the study folder argument (N2)
ok(identical(unname(nx), c(1L, 2L)) && identical(readLines(file.path(nd, "stem_rows_kinds.txt")), "d1") && identical(sort(readLines(file.path(nd, "stem_rows_open.txt"))), c("d2", "d3")) && identical(readLines(file.path(nd, "stem_nodes.txt")), c("n1", "n2", "o1", "o2")) &&
   identical(readLines(file.path(nd, "stem_second_epyc.txt")), "d3") && identical(readLines(file.path(nd, "stem_second_xeon_avx512.txt")), "d2") && nrow(utils::read.delim(file.path(nd, "stem_second_index.tsv"))) == 2L && !any(startsWith(utils::read.delim(file.path(nd, "stem_second_index.tsv"))$rows_file, "/")),   # L2D_C.F4_fix2: relative paths (N2)
   "audit 7, a reading leaves the rows that need the kinds, all the open rows in one file, the node names for the node script and one rows file per kind of the stored side's node (with an index)")
# ---- 18 and 22: the runner hash and the texts of stage 6
t_v1 <- paste(rl("R/kn_l2d_cpl_fc_task.R"), collapse = "\n"); t_v2 <- paste(rl("R/kn_l2d_cpl_fc_task_Ver3.R"), collapse = "\n")
ok(grepl('"kn_l2d_s6_fc_lib.R"', t_v1) && !grepl('"kn_l2d_s6_fc_lib.R"', t_v2) && grepl('digest::digest\\(file = file.path\\(KN_STUDY, "R", "kn_l2d_cpl_fc_lib_Ver3.R"\\)', t_v2), "audit 18, the runner hash named stage 6's library in the first version; Ver2 hashes stage C's own library")
txt_v1 <- paste(unlist(lapply(c("R/kn_l2d_cpl_fc_make_tasks.R", "hpc/l2d_cpl_fc_submit.sh"), rl)), collapse = "\n"); txt_v2 <- paste(unlist(lapply(c("R/kn_l2d_cpl_fc_make_tasks_Ver3.R", "hpc/l2d_cpl_fc_submit_Ver3.sh"), function(f) { x <- rl(f); x[!grepl("^\\s*#", x)] })), collapse = "\n")
ok(grepl('"S-6b"|D2d_U3U4_r2.md 15.2|a stage-4 label|--check-only', txt_v1) && !grepl('"S-6b"|D2d_U3U4_r2.md 15.2|a stage-4 label|--check-only', txt_v2), "audit 22, the first version's messages name stop S-6b, design/D2d_U3U4_r2.md 15.2, a stage-4 label and --check-only; Ver2's messages do not")
# ---- 1, 14, 20, 23: the text of the scripts (the behaviour is run in the chain; these lines show what the first version did and Ver2 no longer does)
rc1 <- paste(rl("R/kn_l2d_cpl_fc_refcheck.R"), collapse = "\n"); rc2 <- paste(rl("R/kn_l2d_cpl_fc_refcheck_Ver3.R"), collapse = "\n")
ok(grepl("nodes <- truth\\$nodes", rc1) && grepl('file.path\\(root, "truths", "truth", rate', rc1) && !grepl("nodes <- truth\\$nodes", rc2) && grepl("tr <- rec\\$truth", rc2) && grepl('file.path\\(root, "truths", u\\$generator\\[i\\]', rc2) && grepl('identical\\(as.character\\(rec\\$status\\), "ok"\\)', rc2),
   "audit 1, the first version reads `truth$nodes` of the record (one level too high) from a place only the mirror had (truths/truth/<rate>/); Ver2 reads rec$truth$nodes, stops on a NULL or a status that is not ok, from <label>/truths/<generator>/ where the truth task writes")
ok(regexpr("kl2f_rc_c4\\(tinfo", rc1) < regexpr("ds <- readRDS\\(ds_file\\)", rc1) && regexpr("is.null\\(ds\\$counts\\)", rc2) < regexpr("kl2f_rc_c4\\(tinfo", rc2), "audit 14, the first version asks C4 before it reads the data set (a data set without cells is a stop); Ver2 reads the data set first and exempts one without cells")
sc1 <- paste(rl("R/kn_l2d_cpl_fc_score.R"), collapse = "\n"); sc2 <- paste(rl("R/kn_l2d_cpl_fc_score_Ver3.R"), collapse = "\n")
ok(grepl("pass = isTRUE\\(same\\), verdict = verdict\\(same, n_new, n_old\\)", sc1) && grepl("verdict_stop\\(r\\$ok\\)", sc2) && grepl("a difference in R1 or S is a stop on any kind of node", sc2), "audit 20, the first version gives every item (R1 and S too) the node rule's `OPEN`; Ver2 stops on a difference in R1 and S on any kind of node")
ok(!grepl("never overwritten: its first", rc1) && grepl("a reading is never overwritten", rc2) && grepl("never overwritten", sc2), "audit 23, the first version wrote its refcheck table under the same name for every reading; Ver2 refuses to overwrite one")
# ---- 2: the probe row against a record of the chain (when the chain's scratch exists)
SCR <- Sys.getenv("KN_L2D_CPLFC_SCRATCH", file.path(study, "results_local", "l2d_cpl_fc_dev", "chain")); ms <- file.path(SCR, "ms"); L <- "l2d_cpl_20261221"; root <- file.path(ms, "results_hpc", "l2d", L)
if (dir.exists(root) && file.exists(file.path(root, "tables", KL2F$tables[["probe"]]))) {
  pt <- utils::read.delim(file.path(root, "tables", KL2F$tables[["probe"]]), stringsAsFactors = FALSE, colClasses = "character"); pt$beta_own <- as.numeric(pt$beta_own)
  probe_of <- function(variant, fn) {
    p <- pt[pt$variant == variant, , drop = FALSE][1L, ]; rate <- p$rate_id; d <- p$dataset_id; a <- p$arm
    info <- kl2f_info(root, "karst", rate, kl2f_fc_id(d, a, rate, p$variant)); fit <- kl2f_fit_info(root, rate, kl2f_fit_id(d, a, rate, KL2F$fit_variant_of[[p$variant]])); fit_rec <- readRDS(fit$file)
    dflt <- kl2f_info(root, "karst", rate, kl2f_fc_id(d, a, rate, KL2F$default_member)); tt <- kl2f_info(root, "ref_true_landscape", rate, kn_run2_fc_id(d, "ref_true_landscape", "both", "none"))
    assign("KE2", utils::modifyList(KE2, list(abm = info$rec$engine$settings)), envir = globalenv())   # the chain's mirror runs a 200-cell engine; the record's own settings are the ones check (b) must find
    fn(p, info, fit, fit_rec, dflt, list(state = "COMPLETED", exit = "0:0"), tt)
  }
  for (v in c("F-L2d-U0", "F-L2d-U2", "F-L2d-U3")) {
    r1 <- probe_of(v, v1("kl2f_probe_row")); r2 <- probe_of(v, kl2f_probe_row)
    if (!isTRUE(r2$pass)) cat("   Ver2 probe row", v, "said:", r2$reason, "| first version:", r1$reason, "\n")
    if (v == "F-L2d-U3") ok(isTRUE(r1$pass) && isTRUE(r2$pass), "audit 2, U3 (rule `continue`): both versions pass the probe row")
    else ok(!isTRUE(r1$pass) && grepl("outside rule is not continue", r1$reason) && isTRUE(r2$pass), sprintf("audit 2, %s (outside rule NA in the record): the first version stops the row (`not continue`), Ver2 passes it", v))
  }
  fr <- readRDS(probe_of("F-L2d-U3", function(p, info, fit, ...) fit$file)); fr$extra$l2d$outside_rule <- NA_character_; tf <- tempfile(fileext = ".rds"); saveRDS(fr, tf)
  r3 <- probe_of("F-L2d-U3", function(p, info, fit, fit_rec, dflt, sl, tt) { fit_rec$extra$l2d$outside_rule <- NA_character_; kl2f_probe_row(p, info, fit, fit_rec, dflt, sl, tt) }); ok(!isTRUE(r3$pass) && grepl("is not continue", r3$reason), "audit 2, made to fail in Ver2: a U3 fit record with NA as its rule is stopped (the rule of record is `continue`)")
} else cat("(finding 2 against a record of the chain: the chain's scratch folder is not there; run the chain first)\n")
cat(sprintf("\n%d passed, %d failed\n", n_ok, fails)); quit(status = if (fails) 1L else 0L)
