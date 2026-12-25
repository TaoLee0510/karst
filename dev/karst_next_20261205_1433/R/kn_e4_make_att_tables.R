# kn_e4_make_att_tables.R -- the attribution task tables of package E, made only from the deficit groups file (step E4; E1 9;
# PLAN_Ver5 9.2, 11.3, 12).
#
#   Rscript R/kn_e4_make_att_tables.R --map MAPDIR --out DIR FC_BASELINE D4_TABLE
#     MAPDIR       the map step's folder (<KN_RUN2_OUT>/e4_tables/<label>): deficit_groups.tsv and comparator_choice.tsv
#     FC_BASELINE  RUN-2's tasks_run2_forecast_baseline.tsv (the data-set rows: development rows through the split guard)
#     D4_TABLE     RUN-2's tasks_run2_fit_d4.tsv (the r1 B7b fits are reused from it by id; D3-T F14: never put in E4's table)
# Writes in DIR, in RUN-2's column layout (so that hpc/run2_submit.sh with --manifest, R/kn_run2_task.R and R/kn_e4_task.R take
# them): tasks_e4_att_fit.tsv (B7b fits of the default arm on the main two-time-point data sets of the deficit groups, lit1-3),
# tasks_e4_att_forecast.tsv (R_fit, R_forecast on main data sets; B7b on two time points; L_in, L_out, S, H; lit4 never),
# e4_att_tables.counts.tsv and e4_att_tables_manifest.tsv. No deficit group: nothing is written but the counts, and it says so.
this <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])
Sys.setenv(KN_STUDY = normalizePath(file.path(dirname(this), "..")))
source(file.path(Sys.getenv("KN_STUDY"), "R", "kn_boot_guard.R"))                  # (1)
suppressPackageStartupMessages(library(digest))                                    # (2)
source(file.path(KN_STUDY, "R", "kn_split_guard.R"))
source(file.path(KN_STUDY, "R", "kn_run2_lib.R"))
source(file.path(KN_STUDY, "R", "kn_measures.R"))
source(file.path(KN_STUDY, "R", "kn_forecast_measures.R"))
source(file.path(KN_STUDY, "R", "kn_e4_lib.R"))
a <- commandArgs(trailingOnly = TRUE)
opt <- function(k) if (k %in% a) a[match(k, a) + 1L] else NULL
map_dir <- opt("--map"); out_dir <- opt("--out")
pos <- a[!(a %in% c("--map", "--out", map_dir, out_dir))]
if (is.null(map_dir) || is.null(out_dir) || length(pos) != 2L) stop("usage: kn_e4_make_att_tables.R --map MAPDIR --out DIR FC_BASELINE D4_TABLE", call. = FALSE)
abs_ <- function(p) if (grepl("^/", p)) p else file.path(KN_STUDY, p)
fc_file <- abs_(pos[[1L]]); d4_file <- abs_(pos[[2L]]); map_dir <- abs_(map_dir)
fc <- kn_split_guard_start(fc_file); kn_run2_assert_guard()                       # (3) last setup step (rule 1)
if (!isTRUE(kn_split_guard_active())) stop("the split guard is not active after the setup", call. = FALSE)
kn_run2_assert_guard()                                                             # rule 2, before the reads
d4 <- kn_dev_rows(utils::read.delim(d4_file, stringsAsFactors = FALSE, quote = "", comment.char = ""))       # rule 3
groups <- utils::read.delim(file.path(map_dir, "deficit_groups.tsv"), stringsAsFactors = FALSE, colClasses = "character")
choice <- utils::read.delim(file.path(map_dir, "comparator_choice.tsv"), stringsAsFactors = FALSE, colClasses = c(base_id = "character"))
ds <- fc[fc$method == "ref_true_landscape", c(KR2$id_fields, "n_tp", "beta_own"), drop = FALSE]   # one row per data set
if (anyDuplicated(ds$dataset_id)) stop("the baseline forecast table has two true-landscape rows of one data set", call. = FALSE)
res <- ke4_att_tables(ds, groups, choice, d4$row_id[d4$kind == "fit"])
dir.create(out_dir, recursive = TRUE, showWarnings = FALSE)
f_cnt <- file.path(out_dir, "e4_att_tables.counts.tsv")
kn_run2_write_tsv(rbind(res$counts, data.frame(item = "deficit groups", n = nrow(groups))), f_cnt)
print(res$counts, row.names = FALSE)
if (is.null(res$forecast)) { cat("no deficit group: no attribution table (E4-att has nothing to run)\n"); quit(status = 0L) }
outs <- file.path(out_dir, c("tasks_e4_att_forecast.tsv", if (!is.null(res$fit)) "tasks_e4_att_fit.tsv"))
kn_run2_write_tsv(res$forecast, outs[1L]); if (!is.null(res$fit)) kn_run2_write_tsv(res$fit, outs[2L])
n_fc <- nrow(res$forecast); n_fit <- if (is.null(res$fit)) 0L else nrow(res$fit)
n_two <- res$counts$n[res$counts$item == "H data sets with two builds"]
cat(sprintf("forecast runs %d (bound %d + one H run per data set where the two measures chose different builds: %d, at most %d); new B7b fits %d (bound %d)\n",
            n_fc, KE4$bound_fc, n_two, KE4$bound_h_extra, n_fit, KE4$bound_fits_new))
if (n_fit > KE4$bound_fits_new) stop("more new B7b fits than the bound", call. = FALSE)
if (n_two > KE4$bound_h_extra || n_fc > KE4$bound_fc + n_two) stop("more forecast runs than the bound (F5): ", n_fc, " > ", KE4$bound_fc, " + ", n_two, call. = FALSE)
rel <- function(p) sub(paste0("^", KN_STUDY, "/"), "", p)
ins <- c(fc_file, d4_file, file.path(map_dir, c("deficit_groups.tsv", "comparator_choice.tsv")),
         file.path(KN_STUDY, "R", c("kn_e4_make_att_tables.R", "kn_e4_lib.R", "kn_run2_lib.R", "kn_forecast_measures.R", "kn_split_guard.R")))
mf <- data.frame(role = c(rep("input", length(ins)), rep("output", length(outs) + 1L)), file = rel(c(ins, outs, f_cnt)),
                 sha256 = vapply(c(ins, outs, f_cnt), kn_run2_sha256, ""), stringsAsFactors = FALSE)
kn_run2_write_tsv(mf, file.path(out_dir, "e4_att_tables_manifest.tsv"))
cat("written:", outs, sep = "\n  ")
