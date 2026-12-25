# kn_d5t_check.R -- the free check of design/D5_L2.md 8.1 item 5 and the T1 reproduction of 8.3, on the fit records of the
# L2-S family of a D5-tab score table (step 2.6a of PLAN_Ver6 11.4; log/D6.md open point 3 and deviation 12:
# kn_d5_free_same() is called here). Both are checks of bit identity: one difference is the stop rule "bit identity" (PLAN 13).
# Run on a compute node (hpc/d5t_job_submit.sh check) before the tables of stage d8 or de8, which refuse without its PASS.
#
#   Rscript R/kn_d5t_check.R TABLE [--label NAME] [--out DIR]
#     TABLE    tasks_d5t_score_d8.tsv or tasks_d5t_score_de8.tsv of R/kn_d5t_make_score_table.R (absolute or relative to KN_STUDY)
#     --label  output folder name (default: the time); --out root (default <KN_RUN2_OUT>/d5t/check). Never overwritten.
#
# Fit records only (no truth object, no score). Every fit is read only when its result file and completed run record exist;
# the counterparts are read by their ids (kn_run2_fit_id_for: same data set and arm; r1 "both"). For each row of TABLE:
#   L2-S (any purpose), status ok, nothing moved          -> "S_default": prediction fitness and sd identical to E2's default
#                                                            record (kn_d5_free_same); deciding
#   L2-S, status ok, moved set = the O-L2 record's chromosomes (stage 2's O-L2 of the same data set and arm, when it exists)
#                                                         -> "S_OL2": identical to that record; deciding (the note says the
#                                                            oracle arm; the default arm's D8 reference is checked too: a tightening)
#   L2-S+O-L2, status ok, nothing moved beyond the given  -> "SO_OL2": identical to the O-L2 record; deciding (log/D6.md 12)
#   L2-S+B7b, status ok, nothing moved                    -> "SB_B7b": against stage 2's B7b record; BESIDE (not in the note)
#   an L2-S record with status error: both error -> "same (both error)"; the counterpart ok -> "not comparable" (counted; a
#                                                            count above 0 is printed as a NOTE for the main session)
#   an ok record of the family without one extra$l2$n_moved -> "defect": a mismatch (fix round 1, A6)
#   L2-S that moved, in chr at lit1-3 or r1, whose O-L2 record is not completed -> S_OL2 "missing" (fix round 1, A7)
#   L2-S with purpose D8-null                              -> T1 reproduction (note 8.3): the record's extra$l2$T1 equals the
#                                                            L2-S-cal record's exactly (both ok); both error: agree; L2-S-cal
#                                                            error with L2-S ok: a conflict (fails); L2-S error with L2-S-cal ok:
#                                                            a conflict when the L2-S-cal T1 is at most the record's tau (nothing
#                                                            was due to move: fix round 1, A3), else "not comparable" (as_alfak
#                                                            of a moved fit may fail), counted
# Writes in <out>/<label>/: free_check.tsv (one row per check, with the run-record sha256 of both fits), t1_check.tsv,
# free_check_summary.tsv, free_check_verdict.txt (line 1 PASS, FAIL or INCOMPLETE; then key=value counts; t1=PASS|FAIL|none),
# manifest.tsv. Exit 0 PASS; 1 FAIL (a mismatch, a status mismatch, a T1 difference or conflict); 2 INCOMPLETE (no failure,
# records missing). Setup (rule 1): kn_guard_install first, packages and sources, kn_split_guard_start(TABLE) LAST; rule 2:
# kn_split_guard_active() after the setup and before every read. No other process reads anything (rule 7).
this <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])
Sys.setenv(KN_STUDY = normalizePath(file.path(dirname(this), "..")))
source(file.path(Sys.getenv("KN_STUDY"), "R", "kn_boot_guard.R"))                  # (1) kn_guard first
suppressPackageStartupMessages(library(digest))                                    # (2) packages and sources
source(file.path(KN_STUDY, "R", "kn_split_guard.R"))
source(file.path(KN_STUDY, "R", "kn_run2_lib.R"))
source(file.path(KN_STUDY, "R", "kn_measures.R"))
source(file.path(KN_STUDY, "R", "kn_d4_score_lib.R"))
source(file.path(KN_STUDY, "R", "kn_d4b_score_lib.R"))
source(file.path(KN_STUDY, "R", "kn_d5t_score_lib.R"))
source(file.path(KN_STUDY, "R", "kn_d5_analysis_lib.R"))                           # kn_d5_free_same (D6; not edited)
a <- commandArgs(trailingOnly = TRUE)
opt <- function(k, d = NULL) if (k %in% a) a[match(k, a) + 1L] else d
label <- opt("--label", format(Sys.time(), "%Y%m%dT%H%M%S")); out_opt <- opt("--out")
pos <- a[!(a %in% c("--label", "--out", label, out_opt))]
if (length(pos) != 1L) stop("usage: kn_d5t_check.R TABLE [--label NAME] [--out DIR]", call. = FALSE)
table_file <- if (grepl("^/", pos[[1L]])) pos[[1L]] else file.path(KN_STUDY, pos[[1L]])
tab <- kn_split_guard_start(table_file); kn_run2_assert_guard()                                             # (3) LAST setup step
if (!isTRUE(kn_split_guard_active())) stop("the split guard is not active after the setup", call. = FALSE)   # rule 2
stopifnot(all(c("dataset_id", "fit_id") %in% names(tab)))
kd4_check_score_table(tab)
if (!all(tab$purpose == KD5S$purpose) || !all(tab$stage %in% c("d8", "de8"))) stop("TABLE is not a D5-tab score table of stage d8 or de8", call. = FALSE)
run2_root <- Sys.getenv("KN_RUN2_OUT", file.path(KN_OUT, "run2"))
odir <- file.path(if (is.null(out_opt)) file.path(run2_root, "d5t", "check") else out_opt, label)
if (dir.exists(odir)) stop("the output folder exists: ", odir, " (never overwritten; give another --label)", call. = FALSE)
dir.create(odir, recursive = TRUE, showWarnings = FALSE)

fit_file_of <- function(id, rate_id) kn_run2_out_file(run2_root, list(kind = "fit", method = "karst", rate_id = rate_id, row_id = id))
rec_sha <- function(f) { l <- readLines(f, warn = FALSE); v <- sub("^result_sha256\t", "", grep("^result_sha256\t", l, value = TRUE)); if (length(v)) v[length(v)] else NA_character_ }
cache <- new.env(parent = emptyenv())
read_fit <- function(id, rate_id) {                                                # list(state, sha, rec) or state "missing"
  if (!is.null(cache[[id]])) return(cache[[id]])
  f <- fit_file_of(id, rate_id)
  kn_run2_assert_guard()
  r <- if (file.exists(f) && file.exists(paste0(f, ".run.tsv"))) list(state = "completed", sha = rec_sha(paste0(f, ".run.tsv")), rec = readRDS(f)) else list(state = "missing", sha = NA_character_, rec = NULL)
  if (!is.null(r$rec) && !identical(r$rec$fit_id, id)) stop("the fit record ", f, " holds another fit", call. = FALSE)
  if (length(ls(cache)) > 200L) rm(list = ls(cache), envir = cache)
  assign(id, r, envir = cache)
  r
}
l2_of <- function(rec) { ex <- rec[["extra", exact = TRUE]]; if (is.list(ex)) ex[["l2", exact = TRUE]] else NULL }
set_of <- function(v) if (is.null(v) || !length(v)) "" else paste(sort(as.integer(v)), collapse = ",")
compare <- function(r, p) {                                                        # r: the L2-S record, p: the counterpart (both completed)
  if (!identical(r$rec$status, "ok")) return(if (identical(p$rec$status, "ok")) "not comparable" else "same (both error)")
  if (!identical(p$rec$status, "ok")) return("MISMATCH (status)")
  if (kn_d5_free_same(r$rec$prediction, p$rec$prediction)) "same" else "MISMATCH (prediction fitness or sd)"
}

# where stage 2 (oracle arm, lit1-3 and r1) and the D8 references (default arm, lit1-3) plan an O-L2 record: group chr (A7)
ol2_planned <- function(w) identical(km_group_of(w$condition_id), "chr") && w$rate_id %in% c("lit1", "lit2", "lit3", "r1")
fam <- tab[tab$variant %in% c("L2-S", "L2-S+O-L2", "L2-S+B7b"), , drop = FALSE]
cat(sprintf("%s: %d rows; %d of the L2-S family\n", basename(table_file), nrow(tab), nrow(fam)))
rows <- list(); t1 <- list()
kn_run2_assert_guard()                                                             # rule 2, before the read loop
for (i in seq_len(nrow(fam))) {
  if (i %% 200L == 1L) kn_run2_assert_guard()
  w <- fam[i, ]
  r <- read_fit(w$fit_id, w$rate_id)
  base <- data.frame(fit_id = w$fit_id, dataset_id = w$dataset_id, variant = w$variant, fit_purpose = w$fit_purpose, arm = w$arm,
                     rate_id = w$rate_id, group = km_group_of(w$condition_id), fit_sha256 = r$sha, stringsAsFactors = FALSE)
  add <- function(check, cp_id, result, cp_sha = NA_character_, detail = "")
    rows[[length(rows) + 1L]] <<- cbind(base, data.frame(check = check, counterpart_id = cp_id, counterpart_sha256 = cp_sha, result = result,
                                                         detail = detail, decides = check != "SB_B7b", stringsAsFactors = FALSE))
  cp <- function(variant) kn_run2_fit_id_for(w$dataset_id, "karst", if (w$arm == "both") "default" else w$arm, variant, w$rate_id)
  if (r$state == "missing") { add(switch(w$variant, `L2-S` = "S_default", `L2-S+O-L2` = "SO_OL2", "SB_B7b"), "", "missing", detail = "L2 record not completed") }
  else {
    l2 <- l2_of(r$rec); ok <- identical(r$rec$status, "ok")
    nm0 <- if (ok && !is.null(l2)) l2[["n_moved", exact = TRUE]] else NULL
    nm <- if (length(nm0) == 1L && is.numeric(nm0) && is.finite(nm0)) as.integer(nm0) else NA_integer_
    if (ok && is.na(nm)) {                                                         # fix round 1, A6: a defect, never "not applicable"
      add("defect", "", "MISMATCH (defect: an ok record without one extra$l2$n_moved)")
    } else if (w$variant == "L2-S") {
      d_id <- cp("default"); d <- read_fit(d_id, w$rate_id)
      if (!ok || isTRUE(nm == 0L)) add("S_default", d_id, if (d$state == "missing") "missing" else compare(r, d), d$sha, if (ok) "nothing moved" else "L2-S error")
      else add("S_default", d_id, "not applicable", d$sha, sprintf("moved %s", set_of(l2[["moved", exact = TRUE]])))
      o_id <- cp("O-L2"); o <- read_fit(o_id, w$rate_id)
      if (ok && isTRUE(nm > 0L) && o$state == "missing" && ol2_planned(w)) {         # fix round 1, A7: counted, never skipped
        add("S_OL2", o_id, "missing", NA_character_, sprintf("moved %s; the O-L2 record is not completed", set_of(l2[["moved", exact = TRUE]])))
      } else if (ok && isTRUE(nm > 0L) && o$state == "completed") {
        och <- set_of(o$rec[["extra", exact = TRUE]][["oracle", exact = TRUE]][["O-L2", exact = TRUE]][["chromosomes", exact = TRUE]])
        mv <- set_of(l2[["moved", exact = TRUE]])
        if (nzchar(och) && identical(mv, och)) add("S_OL2", o_id, compare(r, o), o$sha, sprintf("moved %s = O-L2 %s", mv, och))
        else add("S_OL2", o_id, "not applicable", o$sha, sprintf("moved %s, O-L2 %s", mv, och))
      }
    } else {
      ref <- if (w$variant == "L2-S+O-L2") "O-L2" else "B7b"
      chk <- if (ref == "O-L2") "SO_OL2" else "SB_B7b"
      p_id <- cp(ref); p <- read_fit(p_id, w$rate_id)
      if (!ok || isTRUE(nm == 0L)) add(chk, p_id, if (p$state == "missing") "missing" else compare(r, p), p$sha, if (ok) "nothing moved beyond the given" else "L2-S error")
      else add(chk, p_id, "not applicable", p$sha, sprintf("moved %s", set_of(l2[["moved", exact = TRUE]])))
    }
    if (w$variant == "L2-S" && identical(w$fit_purpose, "D8-null")) {             # note 8.3: T1 reproduction
      c_id <- cp("L2-S-cal"); cr <- read_fit(c_id, w$rate_id)
      res <- if (cr$state == "missing") "missing" else {
        cok <- identical(cr$rec$status, "ok")
        if (ok && cok) { a1 <- l2[["T1", exact = TRUE]]; b1 <- l2_of(cr$rec)[["T1", exact = TRUE]]; if (identical(as.numeric(a1), as.numeric(b1))) "same" else "T1 DIFFERS" }
        else if (!ok && !cok) "same (both error)" else if (ok) "CONFLICT (L2-S-cal error, L2-S ok)" else {
          # fix round 1, A3: with T1 of L2-S-cal at most the record's tau nothing was due to move, so the L2-S task made the
          # fits of the L2-S-cal task: an error against an ok L2-S-cal record is a failure of reproducibility (note 8.3)
          t1c <- as.numeric(l2_of(cr$rec)[["T1", exact = TRUE]]); tau <- suppressWarnings(as.numeric(l2[["tau", exact = TRUE]]))
          if (length(t1c) == 1L && length(tau) == 1L && is.finite(tau) && isTRUE(t1c > tau)) "not comparable (L2-S error, L2-S-cal ok, T1 above tau)"
          else "CONFLICT (L2-S error, L2-S-cal ok, T1 at most tau)"
        }
      }
      t1[[length(t1) + 1L]] <- data.frame(fit_id = w$fit_id, cal_id = c_id, arm = w$arm, rate_id = w$rate_id, fit_sha256 = r$sha, cal_sha256 = cr$sha,
                                          T1 = if (ok) as.numeric(l2[["T1", exact = TRUE]]) else NA_real_,
                                          T1_cal = if (identical(cr$rec$status, "ok")) as.numeric(l2_of(cr$rec)[["T1", exact = TRUE]]) else NA_real_,
                                          result = res, stringsAsFactors = FALSE)
    }
  }
}
fc <- if (length(rows)) do.call(rbind, rows) else data.frame()
t1t <- if (length(t1)) do.call(rbind, t1) else data.frame(result = character(0))
dec <- if (nrow(fc)) fc[fc$decides, , drop = FALSE] else fc
n <- function(x, pat) if (nrow(x)) sum(grepl(pat, x$result)) else 0L
counts <- c(n_rows = nrow(fc), n_deciding = nrow(dec), same = n(dec, "^same"), mismatch = n(dec, "^MISMATCH"), not_applicable = n(dec, "^not applicable"),
            not_comparable = n(dec, "^not comparable"), missing = n(dec, "^missing"), beside_mismatch = n(fc[!fc$decides, , drop = FALSE], "^MISMATCH"),
            t1_rows = nrow(t1t), t1_same = n(t1t, "^same"), t1_differ = n(t1t, "DIFFERS"), t1_conflict = n(t1t, "^CONFLICT"),
            t1_not_comparable = n(t1t, "^not comparable"), t1_missing = n(t1t, "^missing"))
t1_verdict <- if (!nrow(t1t)) "none" else if (counts[["t1_differ"]] + counts[["t1_conflict"]] > 0L) "FAIL" else if (counts[["t1_missing"]] > 0L) "INCOMPLETE" else "PASS"
fail <- counts[["mismatch"]] > 0L || t1_verdict == "FAIL"
verdict <- if (fail) "FAIL" else if (counts[["missing"]] > 0L || t1_verdict == "INCOMPLETE") "INCOMPLETE" else "PASS"
summ <- if (nrow(fc)) stats::aggregate(list(n = rep(1L, nrow(fc))), fc[, c("check", "variant", "arm", "rate_id", "result")], sum) else data.frame()
kn_run2_write_tsv(fc, file.path(odir, "free_check.tsv"))
kn_run2_write_tsv(t1t, file.path(odir, "t1_check.tsv"))
kn_run2_write_tsv(summ, file.path(odir, "free_check_summary.tsv"))
nc_note <- counts[["not_comparable"]] + counts[["t1_not_comparable"]]
if (nc_note > 0L) cat(sprintf("NOTE for the main session: %d check(s) not comparable (an L2-S record in error with its counterpart ok; A3)\n", nc_note))
writeLines(c(verdict, paste0(names(counts), "=", counts), paste0("t1=", t1_verdict), paste0("table=", basename(table_file)),
             paste0("table_sha256=", kn_run2_sha256(table_file)), "tasks=all"), file.path(odir, "free_check_verdict.txt"))
rel <- function(p) sub(paste0("^", KN_STUDY, "/"), "", p)
code <- file.path(KN_STUDY, "R", c("kn_d5t_check.R", "kn_d5_analysis_lib.R", "kn_d5t_score_lib.R", "kn_run2_lib.R"))
of <- file.path(odir, c("free_check.tsv", "t1_check.tsv", "free_check_summary.tsv", "free_check_verdict.txt"))
mf <- data.frame(role = c("input", rep("code", length(code)), rep("output", length(of))), file = rel(c(table_file, code, of)),
                 sha256 = vapply(c(table_file, code, of), kn_run2_sha256, ""), stringsAsFactors = FALSE)
kn_run2_write_tsv(mf, file.path(odir, "manifest.tsv"))
cat(sprintf("free check (note 8.1 item 5): %s; %s; T1 reproduction (note 8.3): %s\n", verdict, paste(names(counts), counts, sep = "=", collapse = ", "), t1_verdict))
cat("written:", odir, "\n")
quit(status = if (verdict == "PASS") 0L else if (verdict == "FAIL") 1L else 2L)
