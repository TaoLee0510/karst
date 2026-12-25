# kn_d5_modes_analyse.R -- the analysis of the modes check of D8 for the L2 forms (step D6 of karst_next writes it, step 2.6
# runs it; design/D5_L2.md 8.2).
#
#   Rscript R/kn_d5_modes_analyse.R [--default FILE] [--forms FILE] [--out DIR] [--partial]
#       FILE defaults: <KN_OUT>/run2/tables/tasks_d5_modes_default.tsv and tasks_d5_modes_forms.tsv (R/kn_d5_make_tables.R
#       modes and d8). Reads every modes record (variants MM-default, MM-L2-S, MM-L2-T-nu<nu>; extra$modes holds the engine's
#       result, R/kn_d5_modes.R) and writes to DIR (default <KN_OUT>/d5_modes/<stamp>):
#         d5_modes_fits.tsv      one row per record: the class of the multi-mode study's rule (kn_d5_modes_class), the
#                                stored mode flat or not, self_return, undetermined, the L2 starts taken, engine failures
#         d5_modes_verdict.tsv   per arm (default, oracle; r1's "both" records serve both) and form: the share of fits with a
#                                "better" or "comparable" second peak and the share of flat stored modes, form and default,
#                                over the data sets on which the engine ran for both; limits 0.03 and 0.05; more than 14 data
#                                sets with an engine failure for either variant: "not evaluable" (= not passed)
#         d5_modes_strata.tsv    beside: classes by stratum (class chr / null / other x rate x interval), self_return of the
#                                default, undetermined
#       --partial: missing records are allowed (a look at the pilot); the verdict is then marked partial.
# Rules (PLAN_Ver6 section 5): kn_boot_guard.R first, then packages and sources, then kn_split_guard_start(<the default modes
# table>) LAST; the forms table through kn_dev_rows; kn_split_guard_active() before the read loop; the only files read are
# the two task tables and the records named by their row ids. No other process.
this <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])
Sys.setenv(KN_STUDY = normalizePath(file.path(dirname(this), "..")))
source(file.path(Sys.getenv("KN_STUDY"), "R", "kn_boot_guard.R"))                  # (1) the strict guard
suppressPackageStartupMessages(library(digest))                                    # (2) packages and sources
source(file.path(KN_STUDY, "R", "kn_split_guard.R"))
source(file.path(KN_STUDY, "R", "kn_run2_lib.R"))
source(file.path(KN_STUDY, "R", "kn_e2_lib.R"))
source(file.path(KN_STUDY, "R", "kn_d2_lib.R"))
source(file.path(KN_STUDY, "R", "kn_d5_lib.R"))
source(file.path(KN_STUDY, "R", "kn_d5_modes.R"))                                  # kn_d5_modes_class (pure)
source(file.path(KN_STUDY, "R", "kn_d5_analysis_lib.R"))                           # kn_d5_modes_verdict (pure)
a <- commandArgs(trailingOnly = TRUE)
opt <- function(k) if (k %in% a) a[match(k, a) + 1L] else NULL
tdir <- file.path(KN_OUT, "run2", "tables")
f_default <- if (is.null(opt("--default"))) file.path(tdir, "tasks_d5_modes_default.tsv") else opt("--default")
f_forms <- if (is.null(opt("--forms"))) file.path(tdir, "tasks_d5_modes_forms.tsv") else opt("--forms")
partial <- "--partial" %in% a
root <- Sys.getenv("KN_RUN2_OUT", file.path(KN_OUT, "run2"))
out_dir <- if (is.null(opt("--out"))) file.path(KN_OUT, "d5_modes", format(Sys.time(), "%Y%m%dT%H%M%S")) else opt("--out")
tab <- kn_split_guard_start(f_default); kn_run2_assert_guard()                                              # (3) LAST setup step
if (!isTRUE(kn_split_guard_active())) stop("the split guard is not active after the setup", call. = FALSE)
if (file.exists(f_forms)) tab <- rbind(tab, kn_dev_rows(utils::read.delim(f_forms, stringsAsFactors = FALSE))[, names(tab)])
if (!all(startsWith(tab$variant, KD5$modes_prefix))) stop("the modes tables hold rows that are not modes variants", call. = FALSE)
cls_of <- function(g) ifelse(g == "chr", "chr", ifelse(g %in% c("ctrl", "flat"), "null", "other"))

kn_run2_assert_guard()
rows <- vector("list", nrow(tab))
for (i in seq_len(nrow(tab))) {
  if (i %% 100L == 1L) kn_run2_assert_guard()
  r <- tab[i, , drop = FALSE]
  out <- kn_run2_out_file(root, r)
  st <- kn_run2_row_state(out)
  v <- kn_d5_parse(r$variant)
  base <- data.frame(row_id = r$row_id, dataset_id = r$dataset_id, variant = r$variant, form = v$form, arm_key = r$arm, rate_id = r$rate_id,
                     interval_days = as.numeric(r$interval_days), group = r$group, class_stratum = cls_of(r$group), status = st, stringsAsFactors = FALSE)
  if (!(st %in% c("ok", "error"))) { rows[[i]] <- cbind(base, data.frame(failed = NA, class = NA_character_, stored_flat = NA, self_return = NA, undetermined = NA, l2_starts = NA_integer_, l2_error = NA_character_)); next }
  rec <- readRDS(out)
  m <- rec$extra$modes
  failed <- !identical(rec$status, "ok") || is.null(m) || !is.null(m$error)
  k <- if (!failed) kn_d5_modes_class(m) else NULL
  rows[[i]] <- cbind(base, data.frame(failed = failed, class = if (failed) NA_character_ else k$class, stored_flat = if (failed) NA else k$stored_flat,
                                      self_return = if (failed) NA else k$self_return, undetermined = if (failed) NA else k$undetermined,
                                      l2_starts = if (failed) NA_integer_ else sum(startsWith(m$starts$type, "wide")),
                                      l2_error = if (failed || is.null(m$l2_starts$error)) NA_character_ else m$l2_starts$error, stringsAsFactors = FALSE))
}
fits <- do.call(rbind, rows)
n_missing <- sum(!(fits$status %in% c("ok", "error")))
cat(sprintf("modes records: %d rows, %d missing, %d engine or fit failures\n", nrow(fits), n_missing, sum(fits$failed %in% TRUE)))
if (n_missing > 0L && !partial) { cat("FAIL: records are missing (run them, or --partial for a look)\n"); quit(status = 1L) }
# one row per data set, arm and variant: "both" (r1) serves the default and the oracle arm
present <- fits[fits$status %in% c("ok", "error"), , drop = FALSE]
by_arm <- rbind(transform(present[present$arm_key %in% c("default", "both"), , drop = FALSE], arm = "default"),
                transform(present[present$arm_key %in% c("oracle", "both"), , drop = FALSE], arm = "oracle"))
verdict <- kn_d5_modes_verdict(by_arm)
verdict$partial <- partial && n_missing > 0L
strata <- stats::aggregate(list(fits = rep(1L, nrow(by_arm)), better = by_arm$class %in% "better", comparable = by_arm$class %in% "comparable",
                                minor = by_arm$class %in% "minor", single = by_arm$class %in% "single", stored_flat = by_arm$stored_flat %in% TRUE,
                                undetermined = by_arm$undetermined %in% TRUE, self_return = by_arm$self_return %in% TRUE, failed = by_arm$failed %in% TRUE),
                           by_arm[c("arm", "variant", "class_stratum", "rate_id", "interval_days")], sum)
dir.create(out_dir, recursive = TRUE, showWarnings = FALSE)
kn_run2_write_tsv(fits, file.path(out_dir, "d5_modes_fits.tsv"))
kn_run2_write_tsv(verdict, file.path(out_dir, "d5_modes_verdict.tsv"))
kn_run2_write_tsv(strata, file.path(out_dir, "d5_modes_strata.tsv"))
print(verdict, row.names = FALSE)
cat(sprintf("written to %s%s\n", out_dir, if (partial && n_missing > 0L) " (PARTIAL)" else ""))
quit(status = 0L)
