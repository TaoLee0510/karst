# kn_e4_make_score_table.R -- the score task table of package E (step E4; E1 2, 10; PLAN_Ver5 11.3).
#
#   Rscript R/kn_e4_make_score_table.R --out DIR --name NAME [--no-change] FC_TABLE [FC_TABLE ...]
#     FC_TABLE    forecast task tables: RUN-2's tasks_run2_forecast_baseline.tsv (with --no-change: one "no change" row per data
#                 set, E1 3), or E4's tasks_e4_att_forecast.tsv (R/kn_e4_make_att_tables.R; without --no-change)
#     --name      the stem of the outputs, e.g. tasks_e4_score_baseline or tasks_e4_score_att
# Reads the forecast tables' development rows only (kn_split_guard_start() last in the setup; each table through kn_dev_rows,
# rule 3). Writes in DIR: NAME.tsv (one row per run, `chunk` = one data set), NAME.counts.tsv, NAME.manifest.tsv (sha256 of the
# inputs, the code and the outputs; hpc/e4_submit.sh compares the table with it).
this <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])
Sys.setenv(KN_STUDY = normalizePath(file.path(dirname(this), "..")))
source(file.path(Sys.getenv("KN_STUDY"), "R", "kn_boot_guard.R"))                  # (1) kn_guard first
suppressPackageStartupMessages(library(digest))                                    # (2) packages and sources
source(file.path(KN_STUDY, "R", "kn_split_guard.R"))
source(file.path(KN_STUDY, "R", "kn_run2_lib.R"))
source(file.path(KN_STUDY, "R", "kn_measures.R"))
source(file.path(KN_STUDY, "R", "kn_forecast_measures.R"))
source(file.path(KN_STUDY, "R", "kn_e4_lib.R"))
a <- commandArgs(trailingOnly = TRUE)
opt <- function(k) if (k %in% a) a[match(k, a) + 1L] else NULL
out_dir <- opt("--out"); name <- opt("--name"); no_change <- "--no-change" %in% a
pos <- a[!(a %in% c("--out", "--name", "--no-change", out_dir, name))]
if (is.null(out_dir) || is.null(name) || !length(pos) || !grepl("^[A-Za-z0-9_.-]+$", name))
  stop("usage: kn_e4_make_score_table.R --out DIR --name NAME [--no-change] FC_TABLE [FC_TABLE ...]", call. = FALSE)
fc_tables <- vapply(pos, function(p) if (grepl("^/", p)) p else file.path(KN_STUDY, p), "", USE.NAMES = FALSE)
kn_split_guard_start(); kn_run2_assert_guard()                                     # (3) last setup step (rule 1)
if (!isTRUE(kn_split_guard_active())) stop("the split guard is not active after the setup", call. = FALSE)

kn_run2_assert_guard()                                                             # rule 2, before the read loop
fc <- do.call(rbind, lapply(fc_tables, function(f) {
  x <- kn_dev_rows(utils::read.delim(f, stringsAsFactors = FALSE, quote = "", comment.char = "", colClasses = c(fit_ids = "character")))   # rule 3
  if (!nrow(x)) return(NULL)
  x$fit_ids[is.na(x$fit_ids)] <- ""
  x$fc_table <- basename(f)
  x
}))
if (is.null(fc)) stop("no development row in the forecast tables", call. = FALSE)
tab <- ke4_score_table(fc, no_change = no_change)
counts <- stats::aggregate(list(n = rep(1L, nrow(tab))), tab[, c("method", "arm", "variant", "rate_id")], sum)
counts <- rbind(counts, data.frame(method = "all", arm = "all", variant = "all", rate_id = "all", n = nrow(tab)),
                data.frame(method = "chunks", arm = "data sets", variant = "all", rate_id = "all", n = max(tab$chunk)))
print(counts, row.names = FALSE)
dir.create(out_dir, recursive = TRUE, showWarnings = FALSE)
f_tab <- file.path(out_dir, paste0(name, ".tsv")); f_cnt <- file.path(out_dir, paste0(name, ".counts.tsv"))
kn_run2_write_tsv(tab, f_tab); kn_run2_write_tsv(counts, f_cnt)
rel <- function(p) sub(paste0("^", KN_STUDY, "/"), "", p)
ins <- c(fc_tables, file.path(KN_STUDY, "R", c("kn_e4_make_score_table.R", "kn_e4_lib.R", "kn_run2_lib.R", "kn_forecast_measures.R", "kn_split_guard.R")))
mf <- data.frame(role = c(rep("input", length(ins)), "output", "output"), file = rel(c(ins, f_tab, f_cnt)),
                 sha256 = vapply(c(ins, f_tab, f_cnt), kn_run2_sha256, ""), stringsAsFactors = FALSE)
kn_run2_write_tsv(mf, file.path(out_dir, paste0(name, ".manifest.tsv")))
cat(sprintf("score table %s: %d runs in %d chunks (data sets)\n", basename(f_tab), nrow(tab), max(tab$chunk)))
