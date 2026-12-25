# kn_d5t_make_score_table.R -- the score task table of one D5-tab stage (step 2.6a of PLAN_Ver6 11.4; design/D5_L2.md 7.4,
# 8.3, 8.4, 9.2, 10.1). Adapted from R/kn_d4b_make_score_table.R (stage 2b; not edited).
#
#   Rscript R/kn_d5t_make_score_table.R --stage STAGE --out DIR TABLE...
#     STAGE  cal | d8 | de8 (R/kn_d5t_score_lib.R kd5t_stage_rows says what each stage holds)
#       cal  TABLEs: tasks_d5_cal.tsv, tasks_run2_fit_baseline.tsv                       (the N-d quantities for the freeze)
#       d8   TABLEs: tasks_d5_d8.tsv, tasks_d5_d8_ref.tsv, tasks_d5_cal.tsv, tasks_run2_fit_baseline.tsv, tasks_run2_fit_d4.tsv
#       de8  TABLEs: the DE8 task tables, tasks_d5_d8.tsv, tasks_d5_cal.tsv, tasks_run2_fit_baseline.tsv
#     (absolute or relative to KN_STUDY); --out folder of the outputs (default <KN_OUT>/run2/d5t/score_table_<stage>)
#
# Reads the fit tables' development rows only (kn_split_guard_start() is the last setup step; every table through kn_dev_rows,
# rule 3), the frozen calibration (stages d8, de8; no split column), and for d8 and de8 the ledger tie (R/kn_d5t_tie_lib.R) and
# the d8 tables' manifest (d5_tables_manifest_d8.tsv beside tasks_d5_d8.tsv): the stage refuses unless the tie holds and the d8
# tables are the outputs of R/kn_d5_make_tables_Ver2.R under that tie and that calibration (log/D7.md F9). Writes in DIR:
#   tasks_d5t_score_<stage>.tsv          one row per KARST fit (`task`), `chunk` = one data set (one Slurm task)
#   d5t_score_tables_counts_<stage>.tsv  rows by arm, variant, fit purpose and rate, and the number of chunks
#   d5t_score_tables_manifest_<stage>.tsv  sha256 of the inputs, the code and the outputs (hpc/d5t_submit.sh compares the table)
# KN_D5T_ROOT (tests only; refused inside a Slurm job): the folder whose design/ holds the frozen calibration and the tie.
this <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])
Sys.setenv(KN_STUDY = normalizePath(file.path(dirname(this), "..")))
source(file.path(Sys.getenv("KN_STUDY"), "R", "kn_boot_guard.R"))                  # (1) kn_guard first
suppressPackageStartupMessages(library(digest))                                    # (2) packages and sources
source(file.path(KN_STUDY, "R", "kn_split_guard.R"))
source(file.path(KN_STUDY, "R", "kn_run2_lib.R"))
source(file.path(KN_STUDY, "R", "kn_measures.R"))
source(file.path(KN_STUDY, "R", "kn_e2_lib.R"))                                    # kn_e2_defect (kn_d5_frozen)
source(file.path(KN_STUDY, "R", "kn_d2_lib.R"))                                    # kn_d2_file_sha256 (kn_d5_frozen)
source(file.path(KN_STUDY, "R", "kn_d5_lib.R"))                                    # KD5, kn_d5_frozen
source(file.path(KN_STUDY, "R", "kn_d4_score_lib.R"))
source(file.path(KN_STUDY, "R", "kn_d4b_score_lib.R"))
source(file.path(KN_STUDY, "R", "kn_d5t_score_lib.R"))
source(file.path(KN_STUDY, "R", "kn_d5t_tie_lib.R"))
a <- commandArgs(trailingOnly = TRUE)
opt <- function(k) if (k %in% a) a[match(k, a) + 1L] else NULL
stage <- opt("--stage")
if (is.null(stage) || !(stage %in% KD5S$stages)) stop("usage: kn_d5t_make_score_table.R --stage cal|d8|de8 --out DIR TABLE...", call. = FALSE)
out_dir <- if (is.null(opt("--out"))) file.path(KN_OUT, "run2", "d5t", paste0("score_table_", stage)) else opt("--out")
pos <- a[!(a %in% c("--out", "--stage", out_dir, stage))]
if (!length(pos)) stop("no fit table given", call. = FALSE)
fit_tables <- vapply(pos, function(p) if (grepl("^/", p)) p else file.path(KN_STUDY, p), "", USE.NAMES = FALSE)
root <- kd5t_root(KN_STUDY)
kn_split_guard_start(); kn_run2_assert_guard()                                     # (3) last setup step (rule 1)
if (!isTRUE(kn_split_guard_active())) stop("the split guard is not active after the setup", call. = FALSE)

# ---- the freeze and the ledger tie (stages d8, de8) ----
fz <- NULL; tie <- NULL
if (stage != "cal") {
  kn_run2_assert_guard()
  fz <- kn_d5_frozen(study = root)
  if (is.null(fz)) stop("no frozen calibration (", KD5$calibration_file, "): stage ", stage, " comes after the freeze", call. = FALSE)
  tie <- kd5t_tie_check(root)
  d8_file <- fit_tables[basename(fit_tables) == "tasks_d5_d8.tsv"]
  if (length(d8_file) != 1L) stop("stage ", stage, " needs tasks_d5_d8.tsv among the tables", call. = FALSE)
  mfile <- file.path(dirname(d8_file), "d5_tables_manifest_d8.tsv")
  if (!file.exists(mfile)) stop("no manifest ", mfile, call. = FALSE)
  mf <- utils::read.delim(mfile, stringsAsFactors = FALSE, colClasses = "character", quote = "", comment.char = "")
  tabs8 <- fit_tables[basename(fit_tables) %in% c("tasks_d5_d8.tsv", "tasks_d5_d8_ref.tsv")]
  p <- kd5t_d8_manifest_problems(mf, tie$sha256, fz$sha256, stats::setNames(vapply(tabs8, kn_run2_sha256, ""), basename(tabs8)))
  if (length(p)) stop(paste(c("the d8 tables are not tied to the ledger:", paste0("  - ", p)), collapse = "\n"), call. = FALSE)
  cat(sprintf("frozen calibration %s; ledger tie %s holds (sha256 %s); d8 manifest checked\n", substr(fz$sha256, 1L, 12L), KD5TIE$file, substr(tie$sha256, 1L, 12L)))
}

# ---- the fit tables (development rows; one column set) ----
kn_run2_assert_guard()                                                             # rule 2, before the read loop
cols <- c("task", "row_id", "kind", "purpose", KR2$id_fields, "n_tp", "method", "arm", "variant", "beta_own", "beta_fit", "interval_days", "depth")
fits <- do.call(rbind, lapply(fit_tables, function(f) {
  x <- kn_dev_rows(utils::read.delim(f, stringsAsFactors = FALSE, quote = "", comment.char = ""))   # rule 3
  if (!nrow(x)) return(NULL)
  for (k in setdiff(cols, names(x))) x[[k]] <- NA
  x <- x[, cols]
  x$fit_table <- basename(f)
  x
}))
if (is.null(fits)) stop("no development row in the fit tables", call. = FALSE)
tab <- kd5t_score_table(stage, fits, fz)

counts <- stats::aggregate(list(n = rep(1L, nrow(tab))), tab[, c("arm", "variant", "fit_purpose", "rate_id")], sum)
counts <- counts[order(counts$variant, counts$fit_purpose, counts$arm, counts$rate_id), , drop = FALSE]
counts <- rbind(counts, data.frame(arm = "all", variant = "all", fit_purpose = "all", rate_id = "all", n = nrow(tab)),
                data.frame(arm = "chunks", variant = "data sets", fit_purpose = "all", rate_id = "all", n = max(tab$chunk)))
print(counts, row.names = FALSE)
dir.create(out_dir, recursive = TRUE, showWarnings = FALSE)
f_tab <- file.path(out_dir, sprintf("tasks_d5t_score_%s.tsv", stage))
f_cnt <- file.path(out_dir, sprintf("d5t_score_tables_counts_%s.tsv", stage))
kn_run2_write_tsv(tab, f_tab)
kn_run2_write_tsv(counts, f_cnt)
rel <- function(p) sub(paste0("^", KN_STUDY, "/"), "", p)
ins <- c(fit_tables, if (!is.null(fz)) c(file.path(root, KD5$calibration_file), tie$file),
         file.path(KN_STUDY, "R", c("kn_d5t_make_score_table.R", "kn_d5t_score_lib.R", "kn_d5t_tie_lib.R", "kn_d4b_score_lib.R", "kn_d4_score_lib.R",
                                    "kn_d5_lib.R", "kn_run2_lib.R", "kn_measures.R", "kn_split_guard.R")))
mf_out <- data.frame(role = c(rep("input", length(ins)), "output", "output"), file = rel(c(ins, f_tab, f_cnt)),
                     sha256 = vapply(c(ins, f_tab, f_cnt), kn_run2_sha256, ""), stringsAsFactors = FALSE)
kn_run2_write_tsv(mf_out, file.path(out_dir, sprintf("d5t_score_tables_manifest_%s.tsv", stage)))
print(mf_out, row.names = FALSE)
cat(sprintf("D5-tab score table (%s): %d fits in %d chunks (data sets)\n", stage, nrow(tab), max(tab$chunk)))
