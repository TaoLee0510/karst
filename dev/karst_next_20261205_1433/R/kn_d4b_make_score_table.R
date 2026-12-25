# kn_d4b_make_score_table.R -- the score task table of D4b-tab (step 1.5 of PLAN_Ver6 11.4; design/D1b_OL1B.md 4, 5).
# Adapted from R/kn_d4_make_score_table.R (stage 2; not edited).
#
#   Rscript R/kn_d4b_make_score_table.R --out DIR OL1B_TABLE BASELINE_TABLE D4_TABLE
#     OL1B_TABLE      tasks_d4b_fit_ol1b.tsv of R/kn_d4b_make_tasks.R (the 4,680 O-L1b fits of step 1.9)
#     BASELINE_TABLE  tasks_run2_fit_baseline.tsv of RUN-2 (the reused default fits of the oracle arm; r1 "both")
#     D4_TABLE        tasks_run2_fit_d4.tsv of RUN-2 (the reused B7b fits)
#     (absolute or relative to KN_STUDY)
#     --out           folder of the outputs (default <KN_OUT>/run2/d4b/score_table)
#
# Reads the three fit tables' development rows only (kn_split_guard_start() is the last setup step; every table through
# kn_dev_rows, rule 3); nothing else. Keeps every O-L1b row and, of the same data sets, the default fits of the oracle arm and
# the B7b fits (kd4b_score_rows: exactly one row of each of the four variants per data set, else it stops). Writes in DIR:
#   tasks_d4b_score.tsv              one row per KARST fit (`task`), `chunk` = one data set (one Slurm task)
#   d4b_score_tables_counts.tsv      rows by arm, variant and rate, and the number of chunks
#   d4b_score_tables_manifest.tsv    sha256 of the inputs, the code and the outputs (hpc/d4b_submit.sh compares the table)
# Checks (stage 2's kd4_check_score_table): kind score, method karst, ids begin with the data set id (rule 5), one data set
# per chunk, arm "both" exactly at r1 (D3 R2); and every row in chr, ctx or iso (note 2).
this <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])
Sys.setenv(KN_STUDY = normalizePath(file.path(dirname(this), "..")))
source(file.path(Sys.getenv("KN_STUDY"), "R", "kn_boot_guard.R"))                  # (1) kn_guard first
suppressPackageStartupMessages(library(digest))                                    # (2) packages and sources
source(file.path(KN_STUDY, "R", "kn_split_guard.R"))
source(file.path(KN_STUDY, "R", "kn_run2_lib.R"))
source(file.path(KN_STUDY, "R", "kn_measures.R"))
source(file.path(KN_STUDY, "R", "kn_d4_score_lib.R"))
source(file.path(KN_STUDY, "R", "kn_d4b_score_lib.R"))
a <- commandArgs(trailingOnly = TRUE)
out_dir <- if ("--out" %in% a) a[match("--out", a) + 1L] else file.path(KN_OUT, "run2", "d4b", "score_table")
pos <- a[!(a %in% c("--out", out_dir))]
if (length(pos) != 3L) stop("usage: kn_d4b_make_score_table.R --out DIR OL1B_TABLE BASELINE_TABLE D4_TABLE", call. = FALSE)
fit_tables <- vapply(pos, function(p) if (grepl("^/", p)) p else file.path(KN_STUDY, p), "", USE.NAMES = FALSE)
kn_split_guard_start(); kn_run2_assert_guard()                                     # (3) last setup step (rule 1)
if (!isTRUE(kn_split_guard_active())) stop("the split guard is not active after the setup", call. = FALSE)

kn_run2_assert_guard()                                                             # rule 2, before the read loop
fits <- do.call(rbind, lapply(fit_tables, function(f) {
  x <- kn_dev_rows(utils::read.delim(f, stringsAsFactors = FALSE, quote = "", comment.char = ""))   # rule 3
  if (!nrow(x)) return(NULL)
  x$fit_table <- basename(f)
  x[, c(intersect(c("task", "row_id", "kind", "purpose", KR2$id_fields, "n_tp", "method", "arm", "variant", "beta_own", "beta_fit"), names(x)), "fit_table")]
}))
if (is.null(fits)) stop("no development row in the fit tables", call. = FALSE)
tab <- kd4b_score_table(fits)

counts <- stats::aggregate(list(n = rep(1L, nrow(tab))), tab[, c("arm", "variant", "rate_id")], sum)
counts <- counts[order(counts$arm, match(counts$variant, c(KD4B$reused, KD4B$variants)), counts$rate_id), , drop = FALSE]
counts <- rbind(counts, data.frame(arm = "all", variant = "all", rate_id = "all", n = nrow(tab)),
                data.frame(arm = "chunks", variant = "data sets", rate_id = "all", n = max(tab$chunk)))
print(counts, row.names = FALSE)
dir.create(out_dir, recursive = TRUE, showWarnings = FALSE)
f_tab <- file.path(out_dir, "tasks_d4b_score.tsv")
f_cnt <- file.path(out_dir, "d4b_score_tables_counts.tsv")
kn_run2_write_tsv(tab, f_tab)
kn_run2_write_tsv(counts, f_cnt)
rel <- function(p) sub(paste0("^", KN_STUDY, "/"), "", p)
ins <- c(fit_tables, file.path(KN_STUDY, "R", c("kn_d4b_make_score_table.R", "kn_d4b_score_lib.R", "kn_d4_score_lib.R", "kn_run2_lib.R", "kn_measures.R", "kn_split_guard.R")))
mf <- data.frame(role = c(rep("input", length(ins)), "output", "output"), file = rel(c(ins, f_tab, f_cnt)),
                 sha256 = vapply(c(ins, f_tab, f_cnt), kn_run2_sha256, ""), stringsAsFactors = FALSE)
kn_run2_write_tsv(mf, file.path(out_dir, "d4b_score_tables_manifest.tsv"))
print(mf, row.names = FALSE)
cat(sprintf("D4b score table: %d fits in %d chunks (data sets)\n", nrow(tab), max(tab$chunk)))
