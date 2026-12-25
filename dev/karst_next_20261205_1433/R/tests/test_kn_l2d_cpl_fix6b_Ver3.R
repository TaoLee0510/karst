# test_kn_l2d_cpl_fix6b_Ver3.R: Ver3 of R/tests/test_kn_l2d_cpl_fix6b_Ver2.R (unchanged), the fix of step L2D_C.13_fix: the scorer in force is R/kn_l2d_cpl_score_Ver3.R (its functions are tested here); the marked-copy pairs of the fix are added (changed lines carry `L2D_C.13_fix`).
# test_kn_l2d_cpl_fix6b_Ver2.R: Ver2 of R/tests/test_kn_l2d_cpl_fix6b.R (unchanged), the fix of step L2D_C.12d: the task-table script is kn_l2d_cpl_fit_tasks_Ver3.R (`convergence` is not an item of the stored record; it is reported beside), the Ver2 task-table script is the made-to-fail comparison, and the marked-copy check also compares each Ver3 with its Ver2 (marker `L2D_C.12d_fix`). Changed lines carry `L2D_C.12d_fix`.   # L2D_C.12d_fix
# test_kn_l2d_cpl_fix6b.R -- fix round L2D_C.6bfix (2026-12-20; Sonnet 5.5) of the audit L2D_C.6b of code C: the functions of findings 1, 2, 4, 6, 7, 9, 10 on SYNTHETIC tables with a known answer, each made to fail against the Ver1 function where the finding is a check;
# the marked-copy check of every new version against its Ver1 (marker `L2D_C.6bfix`); the Ver1 files and their tests are unchanged (the hashes of code_set_cpl_v3.txt).
#   Rscript R/tests/test_kn_l2d_cpl_fix6b.R      (KN_L2D_FIX6B_SCRATCH names the scratch folder, else tempdir())
# What is NOT here and where it is: the scripts run in fresh processes as their job scripts call them (R/tests/test_kn_l2d_cpl_entry_Ver2.R), the comparator of note 10.3 (R/tests/test_kn_l2d_cpl_check103.R). No data set, population, fit or table of the study is read.
args_ <- commandArgs(trailingOnly = FALSE)
here <- dirname(normalizePath(sub("^--file=", "", args_[grep("^--file=", args_)])))
study <- normalizePath(file.path(here, "..", ".."))
scratch <- Sys.getenv("KN_L2D_FIX6B_SCRATCH", file.path(tempdir(), "fix6b_scratch")); unlink(scratch, recursive = TRUE); dir.create(scratch, recursive = TRUE); scratch <- normalizePath(scratch)
n_ok <- 0L; fails <- 0L
ok <- function(cond, msg) { if (isTRUE(cond)) { n_ok <<- n_ok + 1L; cat("PASS", msg, "\n") } else { fails <<- fails + 1L; cat("FAIL", msg, "\n") } }
`%||%` <- function(a, b) if (is.null(a)) b else a
Sys.setenv(KN_STUDY = study)
suppressPackageStartupMessages(library(digest))
if (requireNamespace("matrixStats", quietly = TRUE)) invisible(suppressPackageStartupMessages(loadNamespace("matrixStats")))
for (f in c("kn_split_guard.R", "kn_run2_lib.R", "kn_measures.R", "kn_d4_score_lib.R", "kn_d4_table_lib.R", "kn_d4b_score_lib.R", "kn_l1e_lib_Ver3.R", "kn_l2d_cpl_lib.R", "kn_l2d_s6_checks_Ver2.R", "kn_l2d_cpl_prefit_Ver2.R", "kn_l2d_cpl_fit_tasks_Ver3.R", "kn_l2d_cpl_score_Ver3.R")) source(file.path(study, "R", f))   # L2D_C.12d_fix   # L2D_C.13_fix
kn_split_guard_start()      # the guard of the study's own design tables (no table of the study is read); the fixtures are made up
v1 <- new.env(); sys.source(file.path(study, "R", "kn_l2d_cpl_score.R"), envir = v1)          # the Ver1 scorer, for the made-to-fail comparisons (its own environment: the Ver2 functions stay the ones in force)
v1t <- new.env(); sys.source(file.path(study, "R", "kn_l2d_cpl_fit_tasks.R"), envir = v1t)
v2t <- new.env(); sys.source(file.path(study, "R", "kn_l2d_cpl_fit_tasks_Ver2.R"), envir = v2t)   # L2D_C.12d_fix
levs <- c("str", "m0p50", "m0p25", "p0p00", "p0p25"); lv_sets <- stats::setNames(levs, levs)

cat("== 1. finding 1: reading 5's sentences ==\n")
mk_share <- function(lo_o, hi_o, lo_d = lo_o, hi_d = hi_o, extra = NULL) {
  x <- rbind(data.frame(stratum_set = levs, arm = "oracle", rate_set = "lit1-3", saddle = "out", item = "R", setting = "U4a-U4b", level = "all", value = 0.5 * (lo_o + hi_o), lo = lo_o, hi = hi_o, n_base = 15L, stringsAsFactors = FALSE),
             data.frame(stratum_set = levs, arm = "default", rate_set = "lit1-3", saddle = "out", item = "R", setting = "U4a-U4b", level = "all", value = 0.5 * (lo_d + hi_d), lo = lo_d, hi = hi_d, n_base = 15L, stringsAsFactors = FALSE))
  if (!is.null(extra)) x <- rbind(x, extra)
  x
}
mk_w <- function(a, b) data.frame(setting = rep(c("U4a", "U4b"), each = 2L), reading = rep(c("displacement", "branch"), 2L), word = c(a, a, b, b), stringsAsFactors = FALSE)
s <- mk_share(rep(0.5, 5L), rep(0.8, 5L), rep(0.8, 5L), rep(1.2, 5L))           # the main cell: R wholly below 1; the default arm beside: R includes 1
r2 <- kn_l2d_cpl_R_sentences(s, mk_w("follows", "no trend shown"), lv_sets); r1 <- v1$kn_l2d_cpl_R_sentences(s, mk_w("follows", "no trend shown"), lv_sets)
ok(grepl("U4a reads the data", r2$sentence[r2$setting == "U4a"]) && grepl("no summary sentence", r2$sentence[r2$setting == "U4b"]), "R is judged on the main cell: oracle R in [0.5, 0.8] with a default-arm R in [0.8, 1.2] beside and the word `follows`: \"U4a reads the data\"")
ok(grepl("no summary sentence", r1$sentence[r1$setting == "U4a"]), "made to fail: Ver1 mixed the arms and gave no sentence on the same table")
s_in <- mk_share(rep(0.8, 5L), rep(1.2, 5L), rep(0.9, 5L), rep(1.1, 5L))         # the main cell includes 1 (and so does the default arm beside it)
r2 <- kn_l2d_cpl_R_sentences(s_in, mk_w("follows", "no trend shown"), lv_sets); r1 <- v1$kn_l2d_cpl_R_sentences(s_in, mk_w("follows", "no trend shown"), lv_sets)
ok(!any(grepl("do not hold", r2$sentence)) && all(grepl("no summary sentence", r2$sentence)), "R includes 1 and the displacement word of U4a is `follows`, U4b shows no trend: no \"do not hold\" sentence for U4b alone")
ok(any(grepl("do not hold the answer for U4b", r1$sentence)), "made to fail: Ver1 said \"do not hold the answer for U4b\" on this table (per setting, against r3 8.6 item 5)")
r3 <- kn_l2d_cpl_R_sentences(s_in, mk_w("no trend shown", "no trend shown"), lv_sets)
ok(all(grepl("^Data of this kind do not hold the answer: no word of reading 4 shows a trend for U4a or for U4b", r3$sentence)) && all(r3$no_trend_either_setting), "no word shows a trend for either setting and R includes 1 (main cell): \"Data of this kind do not hold the answer\" for both settings")
r4 <- kn_l2d_cpl_R_sentences(s_in, mk_w("no trend shown", "too little to tell"), lv_sets); ok(all(grepl("no summary sentence", r4$sentence)), "a setting with `too little to tell` is not \"no trend\": no sentence")
s_x <- mk_share(rep(0.8, 5L), rep(1.2, 5L), extra = data.frame(stratum_set = levs, arm = "oracle", rate_set = "lit1", saddle = "out", item = "R", setting = "U4a-U4b", level = "all", value = 0.65, lo = 0.5, hi = 0.8, n_base = 5L, stringsAsFactors = FALSE))
ok(all(grepl("do not hold", kn_l2d_cpl_R_sentences(s_x, mk_w("no trend shown", "no trend shown"), lv_sets)$sentence)), "the rows of the rate sets beside (lit1) do not enter: only the main cell (oracle, lit1-3) decides")

cat("== 2. findings 2 and 7: the mode check's records, stops and saddle_stay ==\n")
root_m <- file.path(scratch, "run2m"); fid_of <- function(id, variant) kn_run2_fit_id(id, "karst", "oracle", variant)
put_rec <- function(id, variant, J, dosage, step, structure_ok = TRUE, status = "ok") {
  f <- kn_run2_out_file(root_m, list(kind = "fit", method = "karst", rate_id = "lit2", row_id = fid_of(id, variant))); dir.create(dirname(f), recursive = TRUE, showWarnings = FALSE)
  saveRDS(list(status = status, convergence = 0L, extra = list(l2d = list(objective = J, scale_dosage = dosage, scale_step = step, structure_ok = structure_ok))), f); writeLines(c("item\tvalue", paste0("status\t", status)), paste0(f, ".run.tsv"))
}
box <- KL2DC$scale_box[2L]
ds_m <- data.frame(dataset_id = c("fx_a", "fx_b", "fx_c"), rate_id = "lit2", stringsAsFactors = FALSE); level_of <- stats::setNames(rep("m0p25", 3L), ds_m$dataset_id)
sc_of <- list(fx_a = c(box, box), fx_b = c(0.2, 0.01), fx_c = c(0.01, 0.01))          # fx_a: both scales at the bound (T-hat above T2a, pi-hat 1/2: rule M's numbers, flag `bound`); fx_b: T-hat large, pi-hat far from 1/2; fx_c: T-hat below T2a
refused_for <- function(id, fm) kn_l2d_mode_refused_start(id, fm, "cpl")
for (id in ds_m$dataset_id) for (fm in c("U4a", "U4b")) for (k in 0:4) {
  v <- if (k == 0L) paste0("L2d-", fm) else sprintf("L2d-%s-m%d", fm, k)
  if (k == 4L && refused_for(id, fm)) next
  put_rec(id, v, 100 + 0.0001 * k, sc_of[[id]][1L], sc_of[[id]][2L], structure_ok = !(id == "fx_c" && fm == "U4b" && k == 2L))
}
mt <- kn_l2d_cpl_modes_table(root_m, ds_m, level_of); m1 <- v1$kn_l2d_cpl_modes_table(root_m, ds_m, level_of)
ss2 <- stats::setNames(mt$standard$saddle_stay, mt$standard$dataset_id); ss1 <- stats::setNames(m1$standard$saddle_stay, m1$standard$dataset_id)
ok(isTRUE(ss2[["fx_a"]]) && isFALSE(ss2[["fx_b"]]) && isFALSE(ss2[["fx_c"]]), "finding 7: saddle_stay is rule M's numbers (T-hat above T2a and |pi-hat - 1/2| at most 0.05): TRUE for the fit at the scale bound with pi-hat 1/2, FALSE for the others")
ok(isFALSE(ss1[["fx_a"]]), "made to fail: Ver1 took saddle_stay from the flag (edge of kind saddle) and said FALSE for the fit at the bound")
ok("structure_ok" %in% names(mt$tab) && sum(mt$tab$structure_ok %in% FALSE) == 1L && !("structure_ok" %in% names(m1$tab)), "finding 2: the mode table reads structure_ok of every record (one FALSE here); made to fail: the Ver1 table has no such column")
st <- kn_l2d_cpl_modes_stops(mt$tab)
ok(st$stop && any(grepl("STOP S-C2: 1 fit\\(s\\) failed the structure check: fx_c L2d-U4b-m2", st$lines)) && st$table$n[st$table$item == "structure_not_ok"] == 1L, "a mode fit that is ok with structure_ok FALSE is a stop and the case is listed")
cl <- mt$tab; ok(!kn_l2d_cpl_modes_stops(cl[cl$structure_ok %in% c(TRUE, NA), ])$stop, "without that fit: no stop")
id_ref <- NULL; for (i in sprintf("cand%03d", 1:300)) if (refused_for(i, "U4a")) { id_ref <- i; break }
ok(!is.null(id_ref), "a data set with a refused m4 start of U4a exists among the candidates (the keys decide)")
put_rec(id_ref, "L2d-U4a-m4", 100, 0.03, 0.03); ds_r <- data.frame(dataset_id = id_ref, rate_id = "lit2", stringsAsFactors = FALSE)
mt_r <- kn_l2d_cpl_modes_table(root_m, ds_r, stats::setNames("m0p25", id_ref)); st_r <- kn_l2d_cpl_modes_stops(mt_r$tab)
ok(st_r$stop && any(mt_r$tab$status == "refused_start_with_record") && any(grepl("refused start\\(s\\) have a record", st_r$lines)), "a refused m4 start that has a record is a stop (the table of tasks was not the note's)")
ok(!exists("kn_l2d_cpl_modes_stops", envir = v1, inherits = FALSE), "made to fail: Ver1 has no function that reads either stop (its modes mode only knew the counts of the reading)")

cat("== 3. finding 6: the best start's branch against the standard start's ==\n")
mk_tab <- function(spec) do.call(rbind, lapply(names(spec), function(id) data.frame(dataset_id = id, level_id = "m0p25", form = "U4a", k = 0:4, J = spec[[id]]$J, branch = spec[[id]]$branch, refused_start = FALSE, stringsAsFactors = FALSE)))
spec <- list(d1 = list(J = c(100, 99, 100.5, 100.2, 100.3), branch = c("upper", "lower", "upper", "upper", "upper")),      # the best start (k = 1) is on the other branch
             d2 = list(J = c(100, 100.4, 99.5, 100.2, 100.3), branch = c("upper", "lower", "upper", "upper", "upper")),      # the best start (k = 2) is on the same branch; a worse start is on the other
             d3 = list(J = c(100, 100.1, 100.2, 100.3, 100.4), branch = c("lower", "upper", "upper", "upper", "upper")),     # no start is better than the standard: the standard is the best
             d4 = list(J = c(100, 98, 99, 100.2, 100.3), branch = c("upper", "none", "lower", "upper", "upper")))             # the best start (k = 1) is on `none` against `upper`
rb <- kn_l2d_cpl_modes_reading(mk_tab(spec), NULL)
ok(rb$counts$c_branch_changed == 2L && identical(rb$per$branch_changed[match(names(spec), rb$per$dataset_id)], c(TRUE, FALSE, FALSE, TRUE)) && !("c_branch_changed" %in% names(v1$kn_l2d_cpl_modes_reading(mk_tab(spec), NULL)$counts)), "the count of the data sets in which the best start (lowest J, the standard start unless another is strictly lower) ends on another branch than the standard start: 2 of 4; made to fail: Ver1 counted none")

cat("== 4. finding 9: the gate of 11.8 as a stop ==\n")
g_ok <- kn_l2d_cpl_gate_after_stop(list(gate = list(verdict = "PASS", text = "PASS: ...")))
g_miss <- kn_l2d_cpl_gate_after_stop(list(gate = list(verdict = "MISS (coupling)", text = "MISS ..."))); g_cnt <- kn_l2d_cpl_gate_after_stop(list(gate = list(verdict = "MISS (counts)", text = "MISS ...")))
g_none <- kn_l2d_cpl_gate_after_stop(NULL); g_nog <- kn_l2d_cpl_gate_after_stop(list(gate = NULL, cell = data.frame()))
ok(!g_ok$stop && is.na(g_ok$line) && g_miss$stop && grepl("^STOP S-C2: the gate of 11.8 is a MISS \\(coupling\\)", g_miss$line) && g_cnt$stop && grepl("MISS \\(counts\\)", g_cnt$line) && g_none$stop && g_nog$stop && grepl("could not be made", g_none$line), "PASS is no stop; a MISS (coupling or counts) and a gate that could not be made each print a STOP line (the summary then exits 1: tested in the entry test)")

cat("== 5. findings 4 and 10: the per-record items of the cross-check's table maker ==\n")
key0 <- function(id) sprintf("fit|%s|karst|default", id)
mk_srec <- function(id) list(status = "ok", extra = list(), prediction_on = "nodes", prediction = data.frame(karyotype = "2.2", fitness = 0.1, stringsAsFactors = FALSE), convergence = 0L, seed_key = key0(id), seed = kn_run2_seed(key0(id)), runner_hash = "R1", code_hash = "C1")
ref <- list(runner_hash = "R1", code_hash = "C1")
ok(!length(kn_l2cf_record_items(mk_srec("x1"), "x1", ref)), "a record that meets every item has nothing to list")
muts <- list(`no record` = NULL,
             `status not ok` = modifyList(mk_srec("x1"), list(status = "error")), `no prediction on the nodes` = modifyList(mk_srec("x1"), list(prediction_on = "domain")),   # L2D_C.12d_fix (convergence is not an item since Ver3)
             `seed key or seed is not key0's` = modifyList(mk_srec("x1"), list(seed_key = "fit|other|karst|default")), `seed key or seed is not key0's` = modifyList(mk_srec("x1"), list(seed = 1L)),
             `runner_hash differs` = modifyList(mk_srec("x1"), list(runner_hash = "R2")), `code_hash differs` = modifyList(mk_srec("x1"), list(code_hash = "C2")))
ok(!length(kn_l2cf_record_items(modifyList(mk_srec("x1"), list(convergence = 1L)), "x1", ref)) && any(grepl("convergence not 0", v2t$kn_l2cf_record_items(modifyList(mk_srec("x1"), list(convergence = 1L)), "x1", ref))), "L2D_C.12d: a stored record with convergence 1 (status ok, a prediction, key0, the hashes) meets every item; made to fail: Ver2 left it out")   # L2D_C.12d_fix
for (nm in unique(names(muts))) { i <- which(names(muts) == nm)[1L]; w <- kn_l2cf_record_items(muts[[i]], "x1", ref); ok(length(w) >= 1L && grepl(nm, paste(w, collapse = "; "), fixed = TRUE), sprintf("made to fail: a record with `%s` is listed (%s)", nm, paste(w, collapse = "; "))) }
rd <- data.frame(dataset_id = "a", runner_hash = c("R1", "R1"), code_hash = c("C1", "C1"), stringsAsFactors = FALSE)
ok(identical(kn_l2cf_ref_hashes(rd), ref) && inherits(try(kn_l2cf_ref_hashes(transform(rd, runner_hash = c("R1", "R2"))), silent = TRUE), "try-error"), "the checked records of stage 6 give one runner hash and one code hash; two of either is a stop")
b <- data.frame(dataset_id = c("u1", "u2", "u3"), rate_id = "lit1", stringsAsFactors = FALSE); root_s <- file.path(scratch, "run2s")
for (i in seq_len(nrow(b))) for (arm in c("oracle", "default")) {
  rec <- mk_srec(b$dataset_id[i]); if (i == 2L && arm == "default") rec$convergence <- 1L; if (i == 3L && arm == "oracle") next
  f <- kn_run2_out_file(root_s, list(kind = "fit", method = "karst", rate_id = "lit1", row_id = kn_run2_fit_id(b$dataset_id[i], "karst", arm, "default"))); dir.create(dirname(f), recursive = TRUE, showWarnings = FALSE); saveRDS(rec, f); writeLines(c("item\tvalue", "status\tok"), paste0(f, ".run.tsv"))
}
stt <- kn_l2cf_stored_table(b, root_s, ref)
ok(identical(stt$usable, c(TRUE, TRUE, FALSE)) && identical(stt$conv_default, c(0L, 1L, 0L)) && identical(stt$conv_oracle, c(0L, 0L, NA_integer_)) && grepl("no record", stt$why_oracle[3L]) && identical(v2t$kn_l2cf_stored_table(b, root_s, ref)$usable, c(TRUE, FALSE, FALSE)), "the stored records of both arms are read from stage 2's root: u1 and u2 are usable (u2 has convergence 1 in the default arm: kept, its convergence is read beside), u3 has no oracle record; made to fail: Ver2 left u2 out")   # L2D_C.12d_fix

cat("== 6. every new version differs from its Ver1 only in marked lines; every Ver1 file is unchanged ==\n")
diff_marked <- function(orig_file, new_file, marker) {
  a <- readLines(file.path(study, orig_file), warn = FALSE); b <- readLines(if (startsWith(new_file, "/")) new_file else file.path(study, new_file), warn = FALSE)
  has <- grepl(marker, b); isbeg <- grepl(paste0(marker, " \\(begin"), b); isend <- grepl(paste0(marker, " \\(end\\)"), b)
  depth <- cumsum(isbeg) - cumsum(isend) + isend; marked <- has | depth > 0L
  n <- length(a); m <- length(b); L <- matrix(0, n + 1L, m + 1L); wj <- 1 + 1e-3 * !marked
  for (i in n:1) for (j in m:1) L[i, j] <- max(if (a[i] == b[j]) L[i + 1L, j + 1L] + wj[j] else 0, L[i + 1L, j], L[i, j + 1L])
  i <- 1L; j <- 1L; matched_b <- logical(m); matched_a <- logical(n)
  while (i <= n && j <= m) { if (a[i] == b[j] && abs(L[i, j] - (L[i + 1L, j + 1L] + wj[j])) < 1e-9) { matched_a[i] <- TRUE; matched_b[j] <- TRUE; i <- i + 1L; j <- j + 1L } else if (L[i + 1L, j] >= L[i, j + 1L]) i <- i + 1L else j <- j + 1L }
  unmarked_new <- which(!matched_b & !marked & nzchar(trimws(b)))
  idx_b <- which(matched_b); pos_b <- integer(n); pos_b[matched_a] <- idx_b
  prev <- 0L; bad_del <- integer(0); i <- 1L
  while (i <= n) {
    if (matched_a[i]) { prev <- pos_b[i]; i <- i + 1L; next }
    k <- i; while (k <= n && !matched_a[k]) k <- k + 1L
    nxt <- if (k <= n) pos_b[k] else m + 1L
    if (!any(marked[seq_len(m) > prev & seq_len(m) < nxt])) bad_del <- c(bad_del, i)
    i <- k
  }
  list(unmarked_new = unmarked_new, bad_del = bad_del, balanced = sum(isbeg) == sum(isend), n_new = sum(!matched_b), kept = sum(matched_a), n_old = n)
}
pairs <- list(c("R/kn_l2d_cpl_fit_tasks.R", "R/kn_l2d_cpl_fit_tasks_Ver2.R", "0.8"), c("R/kn_l2d_cpl_score.R", "R/kn_l2d_cpl_score_Ver2.R", "0.9"), c("R/kn_l2d_cpl_prefit.R", "R/kn_l2d_cpl_prefit_Ver2.R", "0.9"),
              c("hpc/l2d_cpl_fit_submit.sh", "hpc/l2d_cpl_fit_submit_Ver2.sh", "0.8"), c("hpc/l2d_cpl_fit_array_task.sh", "hpc/l2d_cpl_fit_array_task_Ver2.sh", "0.8"), c("hpc/l2d_cpl_fit_job.sh", "hpc/l2d_cpl_fit_job_Ver2.sh", "0.8"),
              c("hpc/l2d_cpl_fit_job_submit.sh", "hpc/l2d_cpl_fit_job_submit_Ver2.sh", "0.8"), c("R/tests/test_kn_l2d_cpl_prefit_Ver2.R", "R/tests/test_kn_l2d_cpl_prefit_Ver3.R", "0.9"), c("R/tests/test_kn_l2d_cpl_score.R", "R/tests/test_kn_l2d_cpl_score_Ver2.R", "0.9"),
              c("R/tests/test_kn_l2d_cpl_entry.R", "R/tests/test_kn_l2d_cpl_entry_Ver2.R", "0.5"))
for (p in pairs) {
  d <- diff_marked(p[1L], p[2L], "L2D_C.6bfix")
  ok(length(d$unmarked_new) == 0L && length(d$bad_del) == 0L && d$balanced && d$kept > as.numeric(p[3L]) * d$n_old, sprintf("%s: every line that is not %s's is marked `L2D_C.6bfix` (%d new, %d kept of %d, %d unmarked new, %d unmarked deletions)", p[2L], basename(p[1L]), d$n_new, d$kept, d$n_old, length(d$unmarked_new), length(d$bad_del)))
}
pairs12 <- list(c("R/kn_l2d_cpl_fit_tasks_Ver2.R", "R/kn_l2d_cpl_fit_tasks_Ver3.R", "0.9"), c("hpc/l2d_cpl_fit_submit_Ver2.sh", "hpc/l2d_cpl_fit_submit_Ver3.sh", "0.9"), c("hpc/l2d_cpl_fit_array_task_Ver2.sh", "hpc/l2d_cpl_fit_array_task_Ver3.sh", "0.9"),   # L2D_C.12d_fix
                c("hpc/l2d_cpl_fit_job_Ver2.sh", "hpc/l2d_cpl_fit_job_Ver3.sh", "0.9"), c("hpc/l2d_cpl_fit_job_submit_Ver2.sh", "hpc/l2d_cpl_fit_job_submit_Ver3.sh", "0.9"), c("R/tests/test_kn_l2d_cpl_fix6b.R", "R/tests/test_kn_l2d_cpl_fix6b_Ver2.R", "0.9"),   # L2D_C.12d_fix
                c("R/tests/test_kn_l2d_cpl_score_Ver2.R", "R/tests/test_kn_l2d_cpl_score_Ver3.R", "0.9"), c("R/tests/test_kn_l2d_cpl_entry_Ver2.R", "R/tests/test_kn_l2d_cpl_entry_Ver3.R", "0.5"))   # L2D_C.12d_fix
for (p in pairs12) {   # L2D_C.12d_fix
  d <- diff_marked(p[1L], p[2L], "L2D_C.12d_fix")   # L2D_C.12d_fix
  ok(length(d$unmarked_new) == 0L && length(d$bad_del) == 0L && d$balanced && d$kept > as.numeric(p[3L]) * d$n_old, sprintf("%s: every line that is not %s's is marked `L2D_C.12d_fix` (%d new, %d kept of %d, %d unmarked new, %d unmarked deletions)", p[2L], basename(p[1L]), d$n_new, d$kept, d$n_old, length(d$unmarked_new), length(d$bad_del)))   # L2D_C.12d_fix
}   # L2D_C.12d_fix
tmp <- file.path(scratch, "mut.R"); x <- readLines(file.path(study, "R", "kn_l2d_cpl_score_Ver2.R")); k <- grep("gate_stop) 1L else 0L\\)   # L2D_C.6bfix", x); x[k] <- sub("   # L2D_C.6bfix.*$", "", x[k]); writeLines(x, tmp)
ok(length(k) == 1L && length(diff_marked("R/kn_l2d_cpl_score.R", tmp, "L2D_C.6bfix")$unmarked_new) >= 1L, "made to fail: an unmarked edit of a new version is found")
v3 <- readLines(file.path(study, "results_local", "l2d_cpl_dev", "code_set_cpl_v3.txt")); v3 <- v3[grepl("kn_l2d_cpl_(fit_tasks|score|prefit)\\.R$|l2d_cpl_fit_(submit|array_task|job|job_submit)\\.sh$|test_kn_l2d_cpl_(prefit_Ver2|score|entry)\\.R$", v3)]
h <- sub("^([0-9a-f]{64}) +.*$", "\\1", v3); pth <- sub("^[0-9a-f]{64} +", "", v3)
ok(length(v3) == 10L && all(vapply(seq_along(h), function(i) identical(digest::digest(file = file.path(study, pth[i]), algo = "sha256"), h[i]), NA)), sprintf("the %d Ver1 files and tests that the fix round replaced have the sha256 of code_set_cpl_v3.txt (every earlier version unchanged)", length(v3)))
for (f in c("R/kn_l2d_cpl_fit_tasks_Ver3.R", "R/kn_l2d_cpl_score_Ver3.R", "R/kn_l2d_cpl_prefit_Ver2.R", "R/kn_l2d_cpl_check103.R", "R/tests/test_kn_l2d_cpl_fix6b_Ver3.R", "R/tests/test_kn_l2d_cpl_check103.R", "R/tests/test_kn_l2d_cpl_entry_Ver4.R", "R/tests/test_kn_l2d_cpl_prefit_Ver3.R", "R/tests/test_kn_l2d_cpl_score_Ver4.R", "R/tests/test_kn_l2d_cpl_xw_r1.R")) ok(!inherits(try(parse(file.path(study, f)), silent = TRUE), "try-error"), sprintf("%s parses", f))   # L2D_C.12d_fix   # L2D_C.13_fix
for (f in list.files(file.path(study, "hpc"), pattern = "^l2d_cpl_fit_.*_Ver[234]\\.sh$", full.names = TRUE)) ok(identical(as.integer(system2("bash", c("-n", shQuote(f)))), 0L), sprintf("%s passes `bash -n`", basename(f)))   # L2D_C.12d_fix   # L2D_C.13_fix
pairs13 <- list(c("R/kn_l2d_cpl_score_Ver2.R", "R/kn_l2d_cpl_score_Ver3.R", "0.9"), c("hpc/l2d_cpl_fit_job_Ver3.sh", "hpc/l2d_cpl_fit_job_Ver4.sh", "0.9"), c("hpc/l2d_cpl_fit_job_submit_Ver3.sh", "hpc/l2d_cpl_fit_job_submit_Ver4.sh", "0.9"),   # L2D_C.13_fix
                c("R/tests/test_kn_l2d_cpl_fix6b_Ver2.R", "R/tests/test_kn_l2d_cpl_fix6b_Ver3.R", "0.9"), c("R/tests/test_kn_l2d_cpl_score_Ver3.R", "R/tests/test_kn_l2d_cpl_score_Ver4.R", "0.9"), c("R/tests/test_kn_l2d_cpl_entry_Ver3.R", "R/tests/test_kn_l2d_cpl_entry_Ver4.R", "0.9"))   # L2D_C.13_fix
for (p in pairs13) {   # L2D_C.13_fix
  d <- diff_marked(p[1L], p[2L], "L2D_C.13_fix")   # L2D_C.13_fix
  ok(length(d$unmarked_new) == 0L && length(d$bad_del) == 0L && d$balanced && d$kept > as.numeric(p[3L]) * d$n_old, sprintf("%s: every line that is not %s's is marked `L2D_C.13_fix` (%d new, %d kept of %d, %d unmarked new, %d unmarked deletions)", p[2L], basename(p[1L]), d$n_new, d$kept, d$n_old, length(d$unmarked_new), length(d$bad_del)))   # L2D_C.13_fix
}   # L2D_C.13_fix
cat(sprintf("\n%d passed, %d failed\n", n_ok, fails))
quit(status = if (fails > 0L) 1L else 0L)
