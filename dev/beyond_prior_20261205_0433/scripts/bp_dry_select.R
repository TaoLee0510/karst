# Choose the dry-run tasks: 3 per configuration family, small data sets (so that the dry run is quick), spread over
# timings. Reads the task tables and the driver study's stored seconds. Writes results/step1/dryrun/rows.tsv with
# family, array, row, task_id, needs_patch (whether the family needs variant patches that only lib_bp has).
#   Rscript scripts/bp_dry_select.R
script <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])
study <- normalizePath(file.path(dirname(script), ".."))
drv <- normalizePath(file.path(study, "..", "driver_landscape_20261204_1610"))
root <- file.path(study, "results", "step1")
tab <- function(a, batch = 1L) utils::read.delim(file.path(root, sprintf("tasks_%s_b%d.tsv", a, batch)), stringsAsFactors = FALSE)
secs <- function(id, ft) { f <- file.path(drv, "results", "step1", "fits", ft, paste0(id, ".prov.rds")); if (file.exists(f)) readRDS(f)$seconds else NA_real_ }
fams <- list(
  list(family = "A0", array = "tbd_base", config = "A0", patch = FALSE),
  list(family = "A1", array = "tbd_base", config = "A1", patch = FALSE),
  list(family = "B1", array = "tbd_var_A0", config = "B1.A0", patch = FALSE),
  list(family = "B3", array = "tbd_var_A0", config = "B3.A0", patch = FALSE),
  list(family = "B4b", array = "tbd_var_A0", config = "B4b.A0", patch = TRUE),
  list(family = "B2", array = "tbd_var_A0", config = "B2.A0", patch = FALSE),
  list(family = "D1", array = "tbd_var_A0", config = "D1.A0", patch = FALSE),
  list(family = "X1", array = "tbd_X", config = "X1", patch = TRUE),
  list(family = "H1a", array = "tbd_H", config = "H1a.A0", patch = FALSE),
  list(family = "TBO_A0", array = "tbo", config = "A0", patch = FALSE),
  list(family = "TBO_B1", array = "tbo", config = "B1.A0", patch = FALSE),
  list(family = "G1_A0", array = "g1", config = "A0", patch = FALSE),
  # one task each of the variants whose extract needed care (C1, C2: other design; B8: averaged table; F1: fifth scale;
  # E3: another domain; B7: oracle frame; X3: E1 prediction)
  list(family = "B7", array = "tbd_var_A0", config = "B7.A0", patch = TRUE, n = 1L),
  list(family = "B7b", array = "tbd_B7b", config = "B7b.A0", patch = TRUE, n = 1L),
  list(family = "B7b_A1", array = "tbd_B7b", config = "B7b.A1", patch = TRUE, n = 1L),
  list(family = "B8", array = "tbd_var_A0", config = "B8.A0", patch = TRUE, n = 1L),
  list(family = "C1", array = "tbd_var_A0", config = "C1.A0", patch = TRUE, n = 1L),
  list(family = "C2", array = "tbd_var_A0", config = "C2.A0", patch = TRUE, n = 1L),
  list(family = "F1", array = "tbd_var_A0", config = "F1.A0", patch = TRUE, n = 1L),
  list(family = "E3", array = "tbd_var_A0", config = "E3.A0", patch = TRUE, n = 1L),
  list(family = "X3", array = "tbd_X", config = "X3", patch = TRUE, n = 1L))
rows <- list()
for (f in fams) {
  t <- tab(f$array, if (grepl("^E2", f$config)) 2L else 1L); t <- t[t$config == f$config, , drop = FALSE]
  if (f$array == "tbd_base" || f$array == "tbd_var_A0" || f$array == "tbd_X" || f$array == "tbd_H" || f$array == "tbd_var_A1" || f$array == "tbd_B7b") {
    t$s <- vapply(t$dataset_id, secs, 0, ft = if (f$config %in% c("A1") || grepl("^X", f$config) || grepl("\\.A1$", f$config)) "karst_known" else "karst_default")
  } else if (f$array == "g1") {
    t$s <- vapply(sub("_depth100$", "", t$dataset_id), secs, 0, ft = "karst_default")
  } else t$s <- t$observed          # TB-O: the smallest data sets by observed karyotypes
  t <- t[is.finite(t$s), ]
  t <- t[order(t$s), ]
  # three data sets: from the quick end, spread over timings where there are both
  want <- if (f$array == "tbo") t[round(nrow(t) * c(0.25, 0.5, 0.75)), ] else {
    a <- t[t$s > 2 & t$s < 40, ]; if (nrow(a) < 3L) a <- t
    if ("timing" %in% names(a) && length(unique(a$timing)) > 1L) rbind(head(a[a$timing == "a", ], 2L), head(a[a$timing == "b", ], 1L)) else head(a, 3L)
  }
  if (f$config == "B2.A0") want <- head(t[t$timing == "b" & t$s > 2 & t$s < 40, ], 3L)
  if (!is.null(f$n)) want <- head(want, f$n)
  rows[[length(rows) + 1L]] <- data.frame(family = f$family, array = f$array, batch = if (grepl("^E2", f$config)) 2L else 1L, config = f$config, row = want$row, task_id = want$task_id,
                                          dataset_id = want$dataset_id, base_seconds = want$s, needs_patch = f$patch, stringsAsFactors = FALSE)
}
# the base data sets of the G1 rows, fitted as A0 too: the G1 timing ratio is measured on the same machine
g1 <- rows[[which(vapply(rows, function(r) r$family[[1L]] == "G1_A0", TRUE))]]
base_ids <- sub("_depth100$", "", g1$dataset_id)
tb <- tab("tbd_base"); tb <- tb[tb$config == "A0" & tb$dataset_id %in% base_ids, , drop = FALSE]
tb <- tb[match(base_ids, tb$dataset_id), , drop = FALSE]
rows[[length(rows) + 1L]] <- data.frame(family = "G1_base", array = "tbd_base", batch = 1L, config = "A0", row = tb$row, task_id = tb$task_id,
                                        dataset_id = tb$dataset_id, base_seconds = g1$base_seconds, needs_patch = FALSE, stringsAsFactors = FALSE)
out <- do.call(rbind, rows)
dir.create(file.path(root, "dryrun"), showWarnings = FALSE)
utils::write.table(out, file.path(root, "dryrun", "rows.tsv"), sep = "\t", quote = FALSE, row.names = FALSE)
print(out[c("family", "array", "row", "dataset_id", "base_seconds", "needs_patch")])
