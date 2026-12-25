# kn_d4_make_score_table.R -- the score task table of package D (step D4-tab; PLAN_Ver5 8.2, 11.3).
#
#   Rscript R/kn_d4_make_score_table.R --out DIR FIT_TABLE [FIT_TABLE ...]
#     FIT_TABLE  fit task tables of RUN-2 (R/kn_run2_make_tables.R): tasks_run2_fit_baseline.tsv and tasks_run2_fit_d4.tsv
#                (absolute or relative to KN_STUDY). A later fit table with KARST two-time-point rows (for example E4's
#                B7b fits of the default arm) may be added; its rows are scored the same way.
#     --out      folder of the outputs (default <KN_OUT>/run2/tables)
#
# Reads the fit tables' development rows only (kn_split_guard_start() is the last setup step; every table through
# kn_dev_rows, rule 3); nothing else. Writes in DIR:
#   tasks_d4_score.tsv              one row per KARST fit of a two-time-point data set (`task`), `chunk` = one data set
#                                   (one Slurm task scores every fit of one data set; each output file still holds one fit)
#   d4_score_tables_counts.tsv      rows by arm, variant and rate, and the number of chunks
#   d4_score_tables_manifest.tsv    sha256 of the inputs, the code and the outputs (hpc/d4_submit.sh compares the table with it)
# Checks: kind score, method karst, ids begin with the data set id (rule 5), one data set per chunk, arm "both" exactly at
# r1 (D3 R2), and that every data set with an oracle fit has its default fit in the same arm.
this <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])
Sys.setenv(KN_STUDY = normalizePath(file.path(dirname(this), "..")))
source(file.path(Sys.getenv("KN_STUDY"), "R", "kn_boot_guard.R"))                  # (1) kn_guard first
suppressPackageStartupMessages(library(digest))                                    # (2) packages and sources
source(file.path(KN_STUDY, "R", "kn_split_guard.R"))
source(file.path(KN_STUDY, "R", "kn_run2_lib.R"))
source(file.path(KN_STUDY, "R", "kn_measures.R"))
source(file.path(KN_STUDY, "R", "kn_d4_score_lib.R"))
a <- commandArgs(trailingOnly = TRUE)
out_dir <- if ("--out" %in% a) a[match("--out", a) + 1L] else file.path(KN_OUT, "run2", "tables")
pos <- a[!(a %in% c("--out", out_dir))]
if (!length(pos)) stop("usage: kn_d4_make_score_table.R --out DIR FIT_TABLE [FIT_TABLE ...]", call. = FALSE)
fit_tables <- vapply(pos, function(p) if (grepl("^/", p)) p else file.path(KN_STUDY, p), "", USE.NAMES = FALSE)
kn_split_guard_start(); kn_run2_assert_guard()                                     # (3) last setup step (rule 1)
if (!isTRUE(kn_split_guard_active())) stop("the split guard is not active after the setup", call. = FALSE)

kn_run2_assert_guard()                                                             # rule 2, before the read loop
fits <- do.call(rbind, lapply(fit_tables, function(f) {
  x <- kn_dev_rows(utils::read.delim(f, stringsAsFactors = FALSE, quote = "", comment.char = ""))   # rule 3
  if (!nrow(x)) return(NULL)
  x$fit_table <- basename(f)
  x
}))
if (is.null(fits)) stop("no development row in the fit tables", call. = FALSE)
tab <- kd4_score_table(fits)

# every oracle fit has its default in the same arm (the default of the oracle arm is E2's baseline fit, PLAN 8.2 D4)
key <- paste(tab$dataset_id, tab$arm, sep = "\r")
no_default <- setdiff(unique(key[tab$variant != "default"]), key[tab$variant == "default"])
if (length(no_default)) stop(length(no_default), " data set(s) have an oracle fit without the default fit of the same arm (first: ",
                             sub("\r", " / ", no_default[1L]), "); give the baseline fit table too", call. = FALSE)

counts <- stats::aggregate(list(n = rep(1L, nrow(tab))), tab[, c("arm", "variant", "rate_id")], sum)
counts <- counts[order(counts$arm, match(counts$variant, km_variants), counts$rate_id), , drop = FALSE]
counts <- rbind(counts, data.frame(arm = "all", variant = "all", rate_id = "all", n = nrow(tab)),
                data.frame(arm = "chunks", variant = "data sets", rate_id = "all", n = max(tab$chunk)))
print(counts, row.names = FALSE)
dir.create(out_dir, recursive = TRUE, showWarnings = FALSE)
f_tab <- file.path(out_dir, "tasks_d4_score.tsv")
f_cnt <- file.path(out_dir, "d4_score_tables_counts.tsv")
kn_run2_write_tsv(tab, f_tab)
kn_run2_write_tsv(counts, f_cnt)
rel <- function(p) sub(paste0("^", KN_STUDY, "/"), "", p)
ins <- c(fit_tables, file.path(KN_STUDY, "R", c("kn_d4_make_score_table.R", "kn_d4_score_lib.R", "kn_run2_lib.R", "kn_measures.R", "kn_split_guard.R")))
mf <- data.frame(role = c(rep("input", length(ins)), "output", "output"), file = rel(c(ins, f_tab, f_cnt)),
                 sha256 = vapply(c(ins, f_tab, f_cnt), kn_run2_sha256, ""), stringsAsFactors = FALSE)
kn_run2_write_tsv(mf, file.path(out_dir, "d4_score_tables_manifest.tsv"))
print(mf, row.names = FALSE)
cat(sprintf("score table: %d fits in %d chunks (data sets)\n", nrow(tab), max(tab$chunk)))
