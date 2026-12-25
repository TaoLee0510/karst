# kn_d4b_free_check.R -- the free identity check of design/D1b_OL1B.md 5.2 (F9 of log/D1b_R.md; F7 of log/D2b_A.md).
# Fix round 1 after log/D4b_A.md: A4 (class "acts differ"); the table step now requires this check (A3). Every
# O-L1b fit in which O-L1b did not act must equal the reused stage-2 fit of its data set. Written in step 1.5, audited in
# 1.6, run in 1.8 (the pilot's fits) and 1.10 (all 4,680), on a compute node (hpc/d4b_job_submit.sh free_check).
#
#   Rscript R/kn_d4b_free_check.R TABLE [--tasks LIST] [--label NAME] [--out DIR]
#     TABLE    tasks_d4b_fit_ol1b.tsv of R/kn_d4b_make_tasks.R (absolute or relative to KN_STUDY)
#     --tasks  task numbers of TABLE to check (the pilot: d4b_pilot_list.txt); default every row
#     --label  output folder name (default: the time); --out root (default <KN_RUN2_OUT>/d4b/free_check). Never overwritten.
#
# Fit records only (no truth object, no score, no data set). For each O-L1b row of TABLE: its fit record and the partner's
# (O-L1b -> the default fit of the oracle arm, O-L1b+B7b -> the B7b fit; at r1 arm "both"; ids by kn_run2_fit_id_for), both
# only when the result file and its completed run record exist. A fit whose extra$oracle$acts[["O-L1b"]] is FALSE must give,
# with identical(num.eq = FALSE) (bit for bit; the NA pattern included):
#   status; and when both are "ok": prediction$karyotype, prediction$fitness (KARST predict()$relative_fitness on the node
#   table), domain, convergence.
# The map is not compared (posterior draws; the seed depends on the variant). Classes per row: "same", "MISMATCH" (fields
# named), "acting" (not compared), "acts unknown" (no O-L1b acts in the record: a defect), "acts differ" (oracle$acts[["O-L1b"]]
# and oracle$"O-L1b"$acts differ: a defect; A4 of log/D4b_A.md), "not comparable" (status ok without a
# prediction on the node table: a defect), "missing" (the O-L1b record or the
# partner's is not completed). Writes in <out>/<label>/: free_check.tsv (one row per O-L1b fit), free_check_summary.tsv
# (counts by variant x group x rate x class), free_check_verdict.txt (line 1: PASS, FAIL or INCOMPLETE; then counts), and
# manifest.tsv. Exit 0 PASS (every non-acting fit "same", none unknown, none missing); 1 FAIL (a MISMATCH: the stop "bit
# identity" of PLAN 13; or "acts unknown" / "acts differ" / "not comparable": a defect); 2 INCOMPLETE (no mismatch, but records missing).
# Setup in the order of rule 1: kn_guard_install first, packages and sources, kn_split_guard_start(TABLE) LAST; rule 2:
# kn_split_guard_active() after the setup and before every read. No other process reads anything (rule 7).
this <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])
Sys.setenv(KN_STUDY = normalizePath(file.path(dirname(this), "..")))
source(file.path(Sys.getenv("KN_STUDY"), "R", "kn_boot_guard.R"))                  # (1) kn_guard first
suppressPackageStartupMessages(library(digest))                                    # (2) packages and sources
source(file.path(KN_STUDY, "R", "kn_split_guard.R"))
source(file.path(KN_STUDY, "R", "kn_run2_lib.R"))
source(file.path(KN_STUDY, "R", "kn_measures.R"))
a <- commandArgs(trailingOnly = TRUE)
opt <- function(k, d = NULL) if (k %in% a) a[match(k, a) + 1L] else d
label <- opt("--label", format(Sys.time(), "%Y%m%dT%H%M%S")); out_opt <- opt("--out"); tasks_opt <- opt("--tasks")
pos <- a[!(a %in% c("--label", "--out", "--tasks", label, out_opt, tasks_opt))]
if (length(pos) != 1L) stop("usage: kn_d4b_free_check.R TABLE [--tasks LIST] [--label NAME] [--out DIR]", call. = FALSE)
table_file <- if (grepl("^/", pos[[1L]])) pos[[1L]] else file.path(KN_STUDY, pos[[1L]])
tab <- kn_split_guard_start(table_file); kn_run2_assert_guard()                                             # (3) LAST setup step
if (!isTRUE(kn_split_guard_active())) stop("the split guard is not active after the setup", call. = FALSE)   # rule 2
stopifnot(all(c("dataset_id", "row_id", "variant", "rate_id") %in% names(tab)))
if (!all(tab$variant %in% c("O-L1b", "O-L1b+B7b")) || !all(tab$kind == "fit") || !all(tab$method == "karst"))
  stop("TABLE must hold KARST fits of O-L1b and O-L1b+B7b only (R/kn_d4b_make_tasks.R)", call. = FALSE)
if (!is.null(tasks_opt)) {
  want <- kn_run2_expand(tasks_opt)
  if (length(setdiff(want, tab$task))) stop(length(setdiff(want, tab$task)), " task(s) are not development rows of the table", call. = FALSE)
  tab <- tab[tab$task %in% want, , drop = FALSE]
}
run2_root <- Sys.getenv("KN_RUN2_OUT", file.path(KN_OUT, "run2"))
odir <- file.path(if (is.null(out_opt)) file.path(run2_root, "d4b", "free_check") else out_opt, label)
if (dir.exists(odir)) stop("the output folder exists: ", odir, " (never overwritten; give another --label)", call. = FALSE)
partner_of <- c(`O-L1b` = "default", `O-L1b+B7b` = "B7b")
fit_file <- function(rate_id, fit_id) kn_run2_out_file(run2_root, list(kind = "fit", method = "karst", rate_id = rate_id, row_id = fit_id))
done <- function(f) file.exists(f) && file.exists(paste0(f, ".run.tsv"))
same <- function(x, y) identical(x, y, num.eq = FALSE)
chr1 <- function(v) if (length(v) == 1L && !is.na(v)) as.character(v) else NA_character_

kn_run2_assert_guard()                                                             # rule 2, before the read loop
res <- vector("list", nrow(tab))
for (i in seq_len(nrow(tab))) {
  row <- tab[i, ]
  pv <- partner_of[[row$variant]]
  pid <- kn_run2_fit_id_for(row$dataset_id, "karst", "oracle", pv, row$rate_id)
  fa <- fit_file(row$rate_id, row$row_id); fb <- fit_file(row$rate_id, pid)
  r <- list(task = row$task, fit_id = row$row_id, dataset_id = row$dataset_id, variant = row$variant, group = km_group_of(row$condition_id),
            rate_id = row$rate_id, generator = row$generator, partner_fit_id = pid, status_a = NA_character_, status_b = NA_character_,
            acts = NA, class = "", differs = "", sha256_a = NA_character_, sha256_b = NA_character_)
  kn_run2_assert_guard()
  if (!done(fa)) { r$class <- "missing"; r$differs <- "O-L1b record"; res[[i]] <- r; next }
  r$sha256_a <- kn_run2_sha256(fa)
  x <- readRDS(fa)
  if (!identical(x[["fit_id", exact = TRUE]], row$row_id) || !identical(x[["variant", exact = TRUE]], row$variant)) stop("the fit record ", fa, " is not the row's fit", call. = FALSE)
  r$status_a <- chr1(x[["status", exact = TRUE]])
  acts <- x[["extra", exact = TRUE]][["oracle", exact = TRUE]][["acts", exact = TRUE]]
  act <- if (!is.null(acts) && "O-L1b" %in% names(acts)) as.logical(acts[["O-L1b"]]) else NA
  r$acts <- act
  if (is.na(act)) { r$class <- "acts unknown"; res[[i]] <- r; next }
  blk <- x[["extra", exact = TRUE]][["oracle", exact = TRUE]][["O-L1b", exact = TRUE]][["acts", exact = TRUE]]    # A4: note 4.2's field
  if (!(length(blk) == 1L && identical(as.logical(blk), act))) { r$class <- "acts differ"; r$differs <- "oracle$acts[[O-L1b]] vs oracle$O-L1b$acts"; res[[i]] <- r; next }
  if (isTRUE(act)) { r$class <- "acting"; res[[i]] <- r; next }
  kn_run2_assert_guard()
  if (!done(fb)) { r$class <- "missing"; r$differs <- "partner record"; res[[i]] <- r; next }
  r$sha256_b <- kn_run2_sha256(fb)
  y <- readRDS(fb)
  if (!identical(y[["fit_id", exact = TRUE]], pid) || !identical(y[["variant", exact = TRUE]], pv)) stop("the fit record ", fb, " is not the partner fit", call. = FALSE)
  r$status_b <- chr1(y[["status", exact = TRUE]])
  d <- character(0)
  if (!same(r$status_a, r$status_b)) d <- c(d, "status")
  if (identical(r$status_a, "ok") && identical(r$status_b, "ok")) {
    pa <- x[["prediction", exact = TRUE]]; pb <- y[["prediction", exact = TRUE]]
    if (!same(pa[["karyotype", exact = TRUE]], pb[["karyotype", exact = TRUE]])) d <- c(d, "prediction$karyotype")
    if (!same(pa[["fitness", exact = TRUE]], pb[["fitness", exact = TRUE]])) d <- c(d, "prediction$fitness")
    if (!same(x[["domain", exact = TRUE]], y[["domain", exact = TRUE]])) d <- c(d, "domain")
    if (!same(x[["convergence", exact = TRUE]], y[["convergence", exact = TRUE]])) d <- c(d, "convergence")
  }
  pa_null <- identical(r$status_a, "ok") && is.null(x[["prediction", exact = TRUE]])
  r$class <- if (length(d)) "MISMATCH" else if (pa_null) "not comparable" else "same"
  if (pa_null && !length(d)) d <- "no prediction on the node table"
  r$differs <- paste(d, collapse = ";")
  rm(x, y)
  res[[i]] <- r
}
out <- do.call(rbind, lapply(res, function(r) as.data.frame(r, stringsAsFactors = FALSE)))
summ <- stats::aggregate(list(n = rep(1L, nrow(out))), out[, c("variant", "group", "rate_id", "class")], sum)
summ <- summ[order(summ$variant, summ$group, summ$rate_id, summ$class), , drop = FALSE]
n <- function(k) sum(out$class == k)
verdict <- if (n("MISMATCH") || n("acts unknown") || n("acts differ") || n("not comparable")) "FAIL" else if (n("missing")) "INCOMPLETE" else "PASS"
lines <- c(verdict, sprintf("rows=%d", nrow(out)), sprintf("same=%d", n("same")), sprintf("mismatch=%d", n("MISMATCH")), sprintf("acting=%d", n("acting")),
           sprintf("acts_unknown=%d", n("acts unknown")), sprintf("not_comparable=%d", n("not comparable")), sprintf("acts_differ=%d", n("acts differ")), sprintf("missing=%d", n("missing")),
           sprintf("table=%s", sub(paste0("^", KN_STUDY, "/"), "", table_file)), sprintf("tasks=%s", if (is.null(tasks_opt)) "all" else kn_run2_compress(tab$task)),
           sprintf("time=%s", format(Sys.time(), "%Y-%m-%dT%H:%M:%S%z")))
dir.create(odir, recursive = TRUE, showWarnings = FALSE)
kn_run2_write_tsv(out, file.path(odir, "free_check.tsv"))
kn_run2_write_tsv(summ, file.path(odir, "free_check_summary.tsv"))
writeLines(lines, file.path(odir, "free_check_verdict.txt"))
code <- file.path(KN_STUDY, "R", c("kn_d4b_free_check.R", "kn_run2_lib.R", "kn_measures.R", "kn_split_guard.R"))
of <- file.path(odir, c("free_check.tsv", "free_check_summary.tsv", "free_check_verdict.txt"))
mf <- data.frame(role = c("input", rep("code", length(code)), rep("output", length(of))),
                 file = sub(paste0("^", KN_STUDY, "/"), "", c(table_file, code, of)),
                 sha256 = c(kn_run2_sha256(table_file), vapply(code, function(f) digest::digest(file = f, algo = "sha256"), ""), vapply(of, kn_run2_sha256, "")),
                 stringsAsFactors = FALSE)
kn_run2_write_tsv(mf, file.path(odir, "manifest.tsv"))
cat(lines, sep = "\n"); cat("written:", odir, "\n")
if (n("MISMATCH")) message("kn_d4b_free_check: BIT IDENTITY STOP (PLAN 13): ", n("MISMATCH"), " non-acting O-L1b fit(s) differ from their reused fit (first: ",
                           out$fit_id[out$class == "MISMATCH"][1L], ": ", out$differs[out$class == "MISMATCH"][1L], ")")
quit(status = switch(verdict, PASS = 0L, FAIL = 1L, INCOMPLETE = 2L))
