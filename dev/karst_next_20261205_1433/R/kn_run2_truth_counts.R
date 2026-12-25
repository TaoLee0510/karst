# kn_run2_truth_counts.R -- truth-only count table before D4-fit (step RUN-2; D3 finding F10; D1 4, 6).
#
#   Rscript R/kn_run2_truth_counts.R TABLE [--label NAME]
#     TABLE  tasks_run2_truth.tsv (absolute or relative to KN_STUDY)
#
# From the run records of the truth objects only (their summary items; no truth object, no data set is opened):
#   per data set: large edges in the three edge sets of D1 3.2 (all, obs, unobs), whether each reaches D1's 5 edges;
#   per D1 group x rate set (lit1, lit2, lit3, lit1-3 pooled; lit4 and r1 beside) x edge set: data sets and base landscapes
#   with a usable value (truth valid and at least 5 large edges), and whether the cell can reach D1's minimum of a
#   criterion (10 base landscapes and 20 data sets). A judged cell (D1 4.2) that cannot is a stop for Tao ("ill-posed",
#   PLAN 13) before D4-fit.
#   consequence 4 of DESIGN 11 (truth-invalid condition x design cells, the "fit" measure) with kn_truth_invalid_cells of
#   R/kn_rules_v4.R, from scored_fit and extinct of every data set (needs every truth row completed).
# Writes <KN_RUN2_OUT>/truth_counts/<label or time>/: per_dataset.tsv, groups.tsv, per_base.tsv, truth_cells.tsv (consequence 4),
# missing.tsv (truth rows without a completed record). Prints the judged cells and the verdict.
this <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])
Sys.setenv(KN_STUDY = normalizePath(file.path(dirname(this), "..")))
source(file.path(Sys.getenv("KN_STUDY"), "R", "kn_boot_guard.R"))
suppressPackageStartupMessages(library(digest))
source(file.path(KN_STUDY, "R", "kn_split_guard.R"))
source(file.path(KN_STUDY, "R", "kn_run2_lib.R"))
source(file.path(KN_STUDY, "R", "kn_measures.R"))
source(file.path(KN_STUDY, "R", "kn_rules_v4.R"))                                   # kn_truth_invalid_cells (consequence 4)
source(file.path(KN_STUDY, "R", "kn_run2_truth_lib.R"))                             # kn_run2_truth_counts (functions only)
a <- commandArgs(trailingOnly = TRUE)
label <- if ("--label" %in% a) a[match("--label", a) + 1L] else format(Sys.time(), "%Y%m%dT%H%M%S")
if (!length(a) || startsWith(a[[1L]], "--")) stop("usage: kn_run2_truth_counts.R TABLE [--label NAME]", call. = FALSE)
table_file <- if (grepl("^/", a[[1L]])) a[[1L]] else file.path(KN_STUDY, a[[1L]])
# the truth object summary computed by kn_run2_truth_summary (R/kn_run2_truth_lib.R); copied names
sum_items <- c("theta", "n_edges", "n_large_all", "n_large_obs", "n_large_unobs", "n_event", "n_large_partner", "ok_all", "ok_obs", "ok_unobs", "n_nodes", "n_partners")
tab <- kn_split_guard_start(table_file); kn_run2_assert_guard()                                             # last setup step (rule 1)
if (!all(tab$kind == "truth")) stop("not a truth task table", call. = FALSE)
out_root <- Sys.getenv("KN_RUN2_OUT", file.path(KN_OUT, "run2"))
kn_run2_assert_guard()                                                             # rule 2, before the read loop
rows <- lapply(seq_len(nrow(tab)), function(i) {
  f <- kn_run2_out_file(out_root, tab[i, ])
  if (!(file.exists(f) && file.exists(paste0(f, ".run.tsv")))) return(NULL)
  r <- kn_run2_read_record(paste0(f, ".run.tsv"))
  v <- function(it) kn_run2_record_value(r, it)
  x <- data.frame(task = tab$task[i], dataset_id = tab$dataset_id[i], base_seed = tab$base_seed[i], condition_id = tab$condition_id[i],
                  design_id = tab$design_id[i], generator = tab$generator[i], rate_id = tab$rate_id[i], status = v("status"),
                  scored_fit = v("scored_fit") == "TRUE", extinct = v("extinct") == "TRUE", stringsAsFactors = FALSE)
  for (it in sum_items) x[[it]] <- v(paste0("summary:", it))
  x
})
have <- !vapply(rows, is.null, NA)
if (!any(have)) {   # E3 F18
  cat(sprintf("no truth row of %s has a completed run record under %s: run the truth array first; nothing written\n", basename(table_file), out_root))
  quit(status = 1L)
}
s <- do.call(rbind, rows[have])
for (it in setdiff(sum_items, c("ok_all", "ok_obs", "ok_unobs"))) s[[it]] <- suppressWarnings(as.numeric(s[[it]]))
for (it in c("ok_all", "ok_obs", "ok_unobs")) s[[it]] <- !is.na(s[[it]]) & s[[it]] == "TRUE"
s$truth_valid <- s$scored_fit & s$status == "ok"
odir <- file.path(out_root, "truth_counts", label)
kn_run2_write_tsv(tab[!have, c("task", "row_id")], file.path(odir, "missing.tsv"))
kn_run2_write_tsv(s, file.path(odir, "per_dataset.tsv"))
g <- kn_run2_truth_counts(s, km_level_groups)
kn_run2_write_tsv(g, file.path(odir, "groups.tsv"))
s$group <- km_group_of(s$condition_id)
pb <- stats::aggregate(list(n_datasets = rep(1L, nrow(s)), n_usable_all = s$ok_all & s$truth_valid, n_usable_obs = s$ok_obs & s$truth_valid,
                            n_usable_unobs = s$ok_unobs & s$truth_valid), s[, c("group", "rate_id", "base_seed")], sum)
kn_run2_write_tsv(pb, file.path(odir, "per_base.tsv"))
cells_note <- "not computed: truth rows missing"
if (all(have)) {
  x <- data.frame(condition_id = s$condition_id, design_id = s$design_id, generator = s$generator, rate_id = s$rate_id,
                  landscape_id = sprintf("%s__S%d", s$condition_id, as.integer(s$base_seed)), measure = "fit", scored = s$scored_fit, extinct = s$extinct,
                  stringsAsFactors = FALSE)
  ci <- tryCatch(kn_truth_invalid_cells(x), error = function(e) e)
  if (inherits(ci, "error")) cells_note <- paste("not computed:", conditionMessage(ci)) else {
    kn_run2_write_tsv(ci$cells, file.path(odir, "truth_cells.tsv")); cells_note <- sprintf("%d cell(s) labelled truth-invalid", sum(nzchar(ci$cells$label)))
  }
}
j <- g[g$judged, , drop = FALSE]
cat(sprintf("truth rows with a completed record: %d of %d\n", sum(have), nrow(tab)))
print(j[, c("group", "levels_judged_here", "n_datasets", "n_datasets_usable", "n_base", "n_base_usable", "reachable")], row.names = FALSE)
cat("consequence 4 (fit):", cells_note, "\n")
cat(if (all(j$reachable)) "every judged cell can reach 10 base landscapes and 20 data sets\n" else
      sprintf("STOP (PLAN 13, ill-posed): %d judged cell(s) cannot reach 10 base landscapes and 20 data sets: %s; tell Tao before D4-fit\n",
              sum(!j$reachable), paste(j$group[!j$reachable], collapse = ", ")))
cat("written:", odir, "\n")
