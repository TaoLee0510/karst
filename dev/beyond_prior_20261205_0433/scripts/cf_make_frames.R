# Frames of the confirmation, part 1 (brief W3.5m): the TB-D2 manifest and frame by the rule of step 1's tbd.tsv, and the proof that the rule is the same.
#   Rscript scripts/cf_make_frames.R tbd2
# Writes results/step3/confirm/tbd2/manifest.tsv, results/step3/confirm/frame/{tbd2.tsv, tbd2_cells.tsv, tbd2_rule_check.txt}; never overwrites a frame table that differs.
script <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1L])
study <- normalizePath(file.path(dirname(script), ".."))
Sys.setenv(BP_STUDY = study)
source(file.path(study, "R", "bp_common.R")); source(file.path(study, "R", "bp_frame.R")); source(file.path(study, "R", "cf_frame.R"))
root <- file.path(study, "results", "step3", "confirm"); fdir <- file.path(root, "frame"); dir.create(fdir, recursive = TRUE, showWarnings = FALSE)
w <- function(x, name) { p <- file.path(fdir, name); tmp <- tempfile(fileext = ".tsv"); utils::write.table(x, tmp, sep = "\t", quote = FALSE, row.names = FALSE, na = "NA")
  if (file.exists(p) && !identical(unname(tools::md5sum(tmp)), unname(tools::md5sum(p)))) stop(name, " exists and differs", call. = FALSE); if (!file.exists(p)) file.copy(tmp, p) }
# manifest from the units (same columns as the driver study's manifest)
units <- list.files(file.path(root, "tbd2", "units"), full.names = TRUE)
man <- do.call(rbind, lapply(units, function(f) { u <- readRDS(f); attributes(u) <- attributes(u)[c("names", "class", "row.names")]; u }))
man <- man[order(man$landscape, man$timing, man$role, man$dataset_id, method = "radix"), ]
rownames(man) <- NULL
mf <- file.path(root, "tbd2", "manifest.tsv"); tmp <- tempfile(fileext = ".tsv"); utils::write.table(man, tmp, sep = "\t", quote = FALSE, row.names = FALSE, na = "NA")
if (!file.exists(mf)) file.copy(tmp, mf) else stopifnot(identical(unname(tools::md5sum(tmp)), unname(tools::md5sum(mf))))
cat("units:", length(units), "; manifest rows:", nrow(man), "\n")
# the rule check: cf_frame_tbd() on the DRIVER STUDY's manifest must give step 1's tbd.tsv
drv <- bp_drv_dir(study)
chk <- cf_frame_tbd(file.path(drv, "results", "step1", "manifest.tsv"), drv)
old <- utils::read.delim(file.path(study, "results", "step1", "frame", "tbd.tsv"), stringsAsFactors = FALSE)
old$set <- "tbd"
same_cols <- intersect(names(old), names(chk))
msg <- c(sprintf("rule check: cf_frame_tbd(driver study manifest) has %d rows (tbd.tsv: %d); columns compared: %s", nrow(chk), nrow(old), paste(same_cols, collapse = ",")),
         sprintf("dataset_id sets equal: %s; all compared columns identical in the same row order: %s", setequal(chk$dataset_id, old$dataset_id),
                 isTRUE(all.equal(as.data.frame(chk[order(chk$dataset_id), same_cols], row.names = NULL), as.data.frame(old[order(old$dataset_id), same_cols], row.names = NULL), check.attributes = FALSE))))
cat(msg, sep = "\n")
fr <- cf_frame_tbd(mf, file.path(root, "tbd2"))
fr$source_file <- file.path("results", "step3", "confirm", "tbd2", fr$source_file); fr$source <- "study"
w(fr, "tbd2.tsv"); cells <- bp_frame_cells(fr); w(cells, "tbd2_cells.tsv")
writeLines(msg, file.path(fdir, "tbd2_rule_check.txt"))
cat("TB-D2 frame:", nrow(fr), "data sets;", sum(fr$role == "driver"), "driver,", sum(fr$role == "control"), "control; landscapes", length(unique(fr$landscape)), "\n")
